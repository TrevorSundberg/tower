import {byteOffsets} from './offsets.mjs';
import { CodeOutput } from './code-output.mjs';

// The DOM exposes a self-contained receipt for inspection. The worker can
// reuse the displayed immutable list of writes across many input revisions.
const writeTableJSON = new WeakMap();
function streamJSON(receipt) {
  if (receipt.mode !== 'wholeProgramTemporal' || !Array.isArray(receipt.effects)) return JSON.stringify(receipt);
  const {effects,...fields} = receipt;
  let table = writeTableJSON.get(effects);
  if (table === undefined) {
    table = JSON.stringify(effects);
    writeTableJSON.set(effects,table);
  }
  return JSON.stringify(fields).slice(0,-1) + ',"effects":' + table + '}';
}

function element(tag, className, id, text) {
  const value = document.createElement(tag);
  if (className) value.className = className;
  if (id) value.id = id;
  if (text) value.textContent = text;
  return value;
}

// Separate byte edits in one write can cover the same displayed character.
// Join only their overlapping projections, keeping the byte receipt intact.
function displayChanges(changes, startOf, endOf) {
  let joined;
  for (let i = 1; i < changes.length; i++) {
    const previous = joined?.at(-1) ?? changes[i-1];
    const change = changes[i];
    if (change.occurrence !== undefined && change.occurrence === previous.occurrence
        && change.stream === previous.stream && startOf(change) < endOf(previous)) {
      joined ??= changes.slice(0,i);
      joined[joined.length-1] = {...previous,textEnd:endOf(change)};
    } else joined?.push(change);
  }
  return joined ?? changes;
}

function removalOccurrences({occurrence,effects}) {
  const effectOccurrences = effects?.map(effect => effect.occurrence).filter(id => id !== undefined);
  return effectOccurrences?.length ? effectOccurrences : (occurrence === undefined ? [] : [occurrence]);
}

// Put each marker at a text offset of root without changing the text. A
// marker at the start of a mark goes before the mark.
function placeMarkers(root, markers) {
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  let next = 0, seen = 0, node = walker.nextNode();
  while (node && next < markers.length) {
    const end = seen + node.data.length;
    const {at, marker} = markers[next];
    if (at >= end) { seen = end; node = walker.nextNode(); continue; }
    if (at === seen) (node.parentNode !== root && !node.previousSibling ? node.parentNode : node).before(marker);
    else {
      node = node.splitText(at - seen);
      seen = at;
      walker.currentNode = node;
      node.before(marker);
    }
    next++;
  }
  for (; next < markers.length; next++) root.append(markers[next].marker);
}

// Every result uses the same heading, scrolling body and optional action footer.
export class OutputPane {
  constructor(parent, { id, title, description, output, label = title, syntax, phase, error, limit, downloads }) {
    this.root = element('section', 'execution-column', id);
    const heading = element('h2');
    heading.append(element('span', 'output-title', '', title));
    heading.title = description ?? title;
    this.phase = element('span', 'output-phase', phase);
    this.phase.setAttribute('role', 'img');
    this.phase.hidden = true;
    heading.append(this.phase);
    const body = element('div', 'output-body');
    this.output = element(syntax ? 'div' : 'pre', '', output);
    this.removals = [];
    this.output.setAttribute('aria-label', label);
    body.append(this.output);
    if (syntax) this.code = new CodeOutput(this.output, syntax);
    if (error) {
      const message = element('p', 'runner-error', error);
      message.setAttribute('role', 'alert'); message.hidden = true;
      body.append(message);
    }
    if (limit) {
      const message = element('p', 'runner-error', limit, 'Output limited to 64 KiB.');
      message.hidden = true; body.append(message);
    }
    this.root.append(heading, body);
    if (downloads) {
      this.footer = element('div', 'target-downloads', downloads.id);
      this.size = element('span', '', downloads.size);
      this.link = element('a', '', downloads.link);
      this.footer.hidden = true;
      this.root.append(this.footer);
    }
    parent.append(this.root);
  }
  clearOutputReceipt() {
    this.showRemovals([]);
    delete this.output.dataset.generation;
    delete this.output.dataset.stream;
    this.output.removeAttribute('title');
  }
  clearStreamActivity() {
    if (!this.output.hasAttribute('data-stream')) return;
    for (const mark of this.output.querySelectorAll('mark.stdout-change,mark.stderr-change')) mark.replaceWith(...mark.childNodes);
    for (const seam of this.output.querySelectorAll('.stdout-removal-seam,.stderr-removal-seam')) seam.remove();
    this.clearOutputReceipt();
  }
  setGraphicsStatus(text) {
    if (!text) {
      this.graphicsStatus?.remove();
      return;
    }
    this.graphicsStatus ??= element('p','graphics-status');
    this.graphicsStatus.textContent = text;
    this.output.before(this.graphicsStatus);
  }
  streamStatus(text) {
    this.output.title = text;
  }
  showRemovals(ranges) {
    while (this.removals.length > ranges.length) this.removals.pop().remove();
    for (let i = 0; i < ranges.length; i++) {
      const {start,end,displayStart,displayEnd,preview,previewHex,clipped,stream} = ranges[i];
      const name = stream === 2 ? 'stderr' : 'stdout';
      let badge = this.removals[i];
      if (!badge) {
        badge = element('span','stdout-removal');
        (this.removals.at(-1) ?? this.output).after(badge);
        this.removals.push(badge);
      }
      badge.className = name+'-removal';
      const occurrences = removalOccurrences(ranges[i]);
      if (occurrences.length) badge.dataset.occurrences = occurrences.join(' ');
      else delete badge.dataset.occurrences;
      const count = end - start;
      const coordinates = '[' + start + ', ' + end + ')';
      const sample = previewHex === undefined ? JSON.stringify(preview) : 'hex ' + previewHex;
      badge.textContent = count + (count === 1 ? ' byte removed' : ' bytes removed')
        + (ranges.length > 1 ? ' ' + coordinates : '')
        + (sample === undefined ? '' : ' · ' + sample + (clipped ? '…' : ''));
      badge.title = 'Previous '+name+' bytes ' + coordinates;
      if (displayStart !== undefined && displayEnd !== undefined && displayStart !== start)
        badge.title += ' · Previous display bytes ['+displayStart+', '+displayEnd+')';
    }
  }
  // An output edit is a splice. A removal inside the output also marks its
  // seam there with an empty element labelled by CSS, so the pane's text stays
  // the program output. The badges after the output list every removal.
  showSeams(text, receipt, ranges) {
    const inside = ranges.flatMap((range, index) => range.outputPosition !== undefined &&
      range.outputPosition < receipt.displayBytes ? [{range,index}] : []);
    if (!inside.length) return;
    const offsets = text.length === receipt.displayBytes ? null : byteOffsets(text);
    if (offsets && offsets.length !== receipt.displayBytes + 1) return;
    const markers = inside.map(({range,index}) => {
      const {start,end,stream,outputPosition} = range;
      const name = stream === 2 ? 'stderr' : 'stdout';
      const count = end - start;
      const label = count + (count === 1 ? ' byte removed' : ' bytes removed');
      const marker = element('span', name+'-removal-seam');
      marker.dataset.bytes = String(count);
      marker.dataset.removal = String(index);
      const occurrences = removalOccurrences(range);
      if (occurrences.length) marker.dataset.occurrences = occurrences.join(' ');
      marker.setAttribute('role', 'img');
      marker.setAttribute('aria-label', label);
      marker.title = label + ' here · Previous ' + name + ' bytes [' + start + ', ' + end + ')';
      return {at:offsets ? offsets[outputPosition] : outputPosition, marker};
    }).sort((a, b) => a.at - b.at);
    placeMarkers(this.output, markers);
  }
  showStream(text, receipt) {
    delete this.output.dataset.generation;
    const {entered, reused, reads, writes, replayedStores, bytes, previousBytes} = receipt;
    const wholeProgram = receipt.mode === 'wholeProgramTemporal';
    const summary = wholeProgram
      ? `Whole-program temporal · ${receipt.newSteps} steps executed · ${receipt.reusedSteps} steps reused`
      : `Driver from entry · ${entered} group entries · ${reused} reused · ${reads} loads · ${writes} body stores · ${replayedStores} replayed stores`;
    const ranges = receipt.outputRemovals ?? receipt.stdoutRemovals ?? (receipt.stdoutRemoval ? [receipt.stdoutRemoval] : []);
    let sizeChange = '';
    if (ranges.length) {
      const removed = ranges.reduce((total, {start,end}) => total + (end - start), 0);
      sizeChange = ' · ' + removed + (removed === 1 ? ' byte removed' : ' bytes removed');
    } else if (previousBytes > bytes) {
      sizeChange = ' · Stdout length ' + previousBytes + ' → ' + bytes + ' bytes';
    }
    this.streamStatus(summary + sizeChange);
    this.output.dataset.stream = streamJSON(receipt);
    this.showRemovals(ranges);
    let changes = receipt.outputChanges;
    const offsets = changes?.length && text.length !== receipt.displayBytes && changes[0].textStart === undefined ? byteOffsets(text) : null;
    if (!changes?.length || (offsets && offsets.length !== receipt.displayBytes + 1)) {
      this.output.textContent = text;
      this.showSeams(text, receipt, ranges);
      return;
    }
    const startOf = change => change.textStart ?? offsets?.[change.outputStart] ?? change.outputStart;
    const endOf = change => {
      if (change.textEnd !== undefined || !offsets) return change.textEnd ?? change.outputEnd;
      let end = change.outputEnd;
      while (end < receipt.displayBytes && offsets[end] === offsets[change.outputEnd-1]) end++;
      return offsets[end];
    };
    if (text.length !== receipt.displayBytes) changes = displayChanges(changes,startOf,endOf);
    let cursor = 0, first = 0, next = 0;
    const parts = [];
    // Projected starts and ends stay ordered. Several adjacent byte ranges can
    // cover the same displayed character, even across stdout and stderr.
    while (first < changes.length) {
      if (first === next && cursor < startOf(changes[next])) {
        const start = startOf(changes[next]);
        parts.push(text.slice(cursor,start));
        cursor = start;
      }
      while (next < changes.length && startOf(changes[next]) <= cursor) next++;
      while (first < next && endOf(changes[first]) <= cursor) first++;
      if (first === next) continue;
      const finish = Math.min(endOf(changes[first]),next < changes.length ? startOf(changes[next]) : Infinity);
      const mark = element('mark','','',text.slice(cursor,finish));
      for (let i = first; i < next; i++) {
        const {id,occurrence,site,stream} = changes[i];
        const name = stream === 2 ? 'stderr' : 'stdout';
        mark.classList.add(name+'-change');
        if (next === first+1) {
          if (id !== undefined) mark.dataset.invocation = String(id);
          if (occurrence !== undefined) mark.dataset.occurrence = String(occurrence);
        } else if (occurrence !== undefined) {
          mark.dataset.occurrences = (mark.dataset.occurrences ? mark.dataset.occurrences+' ' : '')+occurrence;
        }
        mark.title += (i === first ? '' : '\n')
          + (wholeProgram ? 'Changed temporal '+name+' bytes · temporal output' : 'Changed temporal stdout bytes · Graph platform_write')
          + (occurrence === undefined && id === undefined ? '' : ' #' + (occurrence ?? id))
          + (site ? ' · ' + site.file + ' bytes [' + site.start + ', ' + site.end + ')' : '');
      }
      parts.push(mark);
      cursor = finish;
    }
    parts.push(text.slice(cursor));
    this.output.replaceChildren(...parts);
    this.showSeams(text, receipt, ranges);
  }
  setPhase(text = '') {
    if (text === this.phase.textContent) return;
    this.phase.textContent = text;
    this.phase.title = text;
    this.phase.setAttribute('aria-label', text);
    const failed = ['Failed','Unavailable','Object emitted · link failed'].includes(text);
    this.phase.dataset.state = failed ? 'error' : 'busy';
    this.phase.hidden = !text;
    this.root.setAttribute('aria-busy', String(!!text && !failed && text !== 'Cancelled'));
  }
  setDownload(bytes, { label, filename, type = 'application/octet-stream' }) {
    if (this.url) URL.revokeObjectURL(this.url);
    this.url = URL.createObjectURL(new Blob([bytes], { type }));
    this.link.href = this.url; this.link.download = filename; this.link.textContent = label;
    this.size.textContent = `${bytes.length.toLocaleString()} bytes`;
    if (!this.link.parentElement) this.footer.append(this.size, this.link);
    this.footer.hidden = false;
  }
  clearDownload() {
    if (this.url) URL.revokeObjectURL(this.url);
    this.url = null;
    this.link.removeAttribute('href');
    this.footer.replaceChildren();
    this.footer.hidden = true;
  }
}
