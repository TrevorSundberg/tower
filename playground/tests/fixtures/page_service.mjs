import {readFileSync} from 'node:fs';
import {runSelectedTest} from '../selected_test.mjs';
import {LanguageService} from '../../src/language-service.mjs';

export function pageService(t) {
  const workers = [];
  const previousDocument = Object.getOwnPropertyDescriptor(globalThis, 'document');
  const previousWorker = Object.getOwnPropertyDescriptor(globalThis, 'Worker');
  globalThis.document = {};
  globalThis.Worker = class extends EventTarget {
    constructor() {
      super();
      this.posted = [];
      workers.push(this);
    }
    postMessage(message, transfer) {
      if (!this.handoff) {
        this.handoff = {port:message.towerCompilerOwner, transfer:Array.isArray(transfer) ? transfer.slice() : undefined};
        this.owner = structuredClone(message, {transfer}).towerCompilerOwner;
        return;
      }
      this.posted.push(message);
    }
    set onmessage(listener) { this.addEventListener('message', listener); }
    reply(id, result) { this.dispatchEvent(new MessageEvent('message', {data:{id, result}})); }
    terminate() { this.owner?.close?.(); this.terminated = true; }
  };
  const service = new LanguageService();
  t.after(() => {
    service.stop();
    for (const [name, previous] of [['document', previousDocument], ['Worker', previousWorker]]) {
      if (previous) Object.defineProperty(globalThis, name, previous);
      else delete globalThis[name];
    }
  });
  return {service, workers};
}

export function pageOwnerImports(current) {
  const handoff = index => current().workers[index].handoff;
  return {
    page_worker_count:() => current().workers.length,
    page_owner_is_port:(_, i) => handoff(i).port instanceof MessagePort,
    page_transfer_count:(_, i) => handoff(i).transfer?.length ?? -1,
    page_owner_slot:(_, i) => handoff(i).transfer?.indexOf(handoff(i).port) ?? -1,
  };
}

const entry = 'page_service_test.tower';
const files = [{path:entry, text:readFileSync(new URL(entry, import.meta.url), 'utf8')}];
export function checkPageOwners(host) {
  runSelectedTest(host, entry, 10, {files, suffix:'_module_test.tower'});
}
