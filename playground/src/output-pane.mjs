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
    this.removal?.remove();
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
  showStream(text, receipt) {
    const {entered, reused, reads, writes, replayedStores, bytes, previousBytes} = receipt;
    const wholeProgram = receipt.mode === 'wholeProgramTemporal';
    const summary = wholeProgram
      ? `Graph · ${receipt.newSteps} new steps · ${receipt.reusedSteps} reused · ${reads} stdin reads · ${writes} stdout writes`
      : `Driver from entry · ${entered} group entries · ${reused} reused · ${reads} loads · ${writes} body stores · ${replayedStores} replayed stores`;
    this.streamStatus(summary + (previousBytes > bytes ? ' · '+(previousBytes-bytes)+' bytes removed' : ''));
    this.output.dataset.stream = JSON.stringify(receipt);
    this.removal?.remove();
    if (receipt.stdoutRemoval) {
      const {start,end,preview,clipped} = receipt.stdoutRemoval;
      const count = end - start;
      this.removal ??= element('span','stdout-removal');
      this.removal.textContent = count + (count === 1 ? ' byte removed' : ' bytes removed')
        + (preview === undefined ? '' : ' · ' + JSON.stringify(preview) + (clipped ? '…' : ''));
      this.removal.title = 'Previous stdout bytes [' + start + ', ' + end + ')';
      this.output.after(this.removal);
    }
    const changes = receipt.outputChanges;
    const offsets = changes?.length && byteOffsets(text);
    if (!offsets || offsets.length !== receipt.displayBytes + 1) {
      this.output.textContent = text;
      return;
    }
    let cursor = 0;
    const parts = [];
    for (const {id,site,outputStart:first,outputEnd:limit} of changes) {
      // A write can split a UTF-8 character shared with the next write.
      let end = limit;
      while (end < receipt.displayBytes && offsets[end] === offsets[limit-1]) end++;
      const start = Math.max(cursor, offsets[first]);
      if (start > cursor) parts.push(text.slice(cursor,start));
      if (offsets[end] > start) {
        const mark = element('mark','stdout-change','',text.slice(start,offsets[end]));
        if (id !== undefined) mark.dataset.invocation = String(id);
        mark.title = (wholeProgram ? 'Changed temporal stdout bytes · Graph output' : 'Changed temporal stdout bytes · Graph platform_write')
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
