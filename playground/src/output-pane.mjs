import {byteOffsets} from './offsets.mjs';
import { CodeOutput } from './code-output.mjs';

function element(tag, className, id, text) {
  const value = document.createElement(tag);
  if (className) value.className = className;
  if (id) value.id = id;
  if (text) value.textContent = text;
  return value;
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
    for (const mark of this.output.querySelectorAll('mark.stdout-change')) mark.replaceWith(...mark.childNodes);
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
      const {start,end,preview,previewHex,clipped} = ranges[i];
      let badge = this.removals[i];
      if (!badge) {
        badge = element('span','stdout-removal');
        (this.removals.at(-1) ?? this.output).after(badge);
        this.removals.push(badge);
      }
      const count = end - start;
      const coordinates = '[' + start + ', ' + end + ')';
      const sample = previewHex === undefined ? JSON.stringify(preview) : 'hex ' + previewHex;
      badge.textContent = count + (count === 1 ? ' byte removed' : ' bytes removed')
        + (ranges.length > 1 ? ' ' + coordinates : '')
        + (sample === undefined ? '' : ' · ' + sample + (clipped ? '…' : ''));
      badge.title = 'Previous stdout bytes ' + coordinates;
    }
  }
  showStream(text, receipt) {
    const {entered, reused, reads, writes, replayedStores, bytes, previousBytes} = receipt;
    const wholeProgram = receipt.mode === 'wholeProgramTemporal';
    const summary = wholeProgram
      ? `Whole-program temporal · ${receipt.newSteps} steps executed · ${receipt.reusedSteps} steps reused`
      : `Driver from entry · ${entered} group entries · ${reused} reused · ${reads} loads · ${writes} body stores · ${replayedStores} replayed stores`;
    const ranges = receipt.stdoutRemovals ?? (receipt.stdoutRemoval ? [receipt.stdoutRemoval] : []);
    let sizeChange = '';
    if (ranges.length) {
      const removed = ranges.reduce((total, {start,end}) => total + (end - start), 0);
      sizeChange = ' · ' + removed + (removed === 1 ? ' byte removed' : ' bytes removed');
    } else if (previousBytes > bytes) {
      sizeChange = ' · Stdout length ' + previousBytes + ' → ' + bytes + ' bytes';
    }
    this.streamStatus(summary + sizeChange);
    this.output.dataset.stream = JSON.stringify(receipt);
    this.showRemovals(ranges);
    const changes = receipt.outputChanges;
    const offsets = changes?.length && byteOffsets(text);
    if (!offsets || offsets.length !== receipt.displayBytes + 1) {
      this.output.textContent = text;
      return;
    }
    let cursor = 0;
    const parts = [];
    for (const {id,site,occurrence,outputStart:first,outputEnd:limit} of changes) {
      // A write can split a UTF-8 character shared with the next write.
      let end = limit;
      while (end < receipt.displayBytes && offsets[end] === offsets[limit-1]) end++;
      const start = Math.max(cursor, offsets[first]);
      if (start > cursor) parts.push(text.slice(cursor,start));
      if (offsets[end] > start) {
        const mark = element('mark','stdout-change','',text.slice(start,offsets[end]));
        if (id !== undefined) mark.dataset.invocation = String(id);
        if (occurrence !== undefined) mark.dataset.occurrence = String(occurrence);
        mark.title = (wholeProgram ? 'Changed temporal stdout bytes · '+(receipt.backend === 'fast' ? 'Fast' : 'Graph')+' output' : 'Changed temporal stdout bytes · Graph platform_write')
          + (id === undefined ? '' : ' #' + id)
          + (site ? ' · ' + site.file + ' bytes [' + site.start + ', ' + site.end + ')' : '');
        parts.push(mark);
      }
      cursor = Math.max(cursor,offsets[end]);
    }
    parts.push(text.slice(cursor));
    this.output.replaceChildren(...parts);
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
