import {CompletionQueries} from '../src/completion-queries.mjs';
import {registerEditorCases} from './editor_suite.mjs';
import {copyText, guestString} from './guest_text.mjs';
import {pageService, pageOwnerImports, checkPageOwners} from './fixtures/page_service.mjs';

const json = (context, pointer) => JSON.parse(guestString(context, pointer));
const edited = (context, pointer) => Object.assign(structuredClone(payload), json(context, pointer));
let page, queries, calls, payload, values;
function valueId(value) {
  const id = values.indexOf(value);
  return id < 0 ? values.push(value) - 1 : id;
}
const byId = id => {
  const call = calls.find(call => call.task.id === id);
  if (!call) throw new Error('Unknown language request ' + id);
  return call;
};
function request(key, payload) {
  const {service} = page;
  const handle = service.request(key, payload);
  const task = service.queued.get(key) ?? service.active;
  const call = {task, handle, delivered:false};
  calls.push(call);
  handle.promise.then(value => Object.assign(call, {delivered:true, value}),
    error => { call.error = error; });
  return handle;
}
await registerEditorCases('completion_queries', ['payload.json'], {
  ...pageOwnerImports(() => page),
  open_queries(context, base) {
    payload = json(context, base);
    // Retire pending work before installing the next independent prediction.
    page.service.stop();
    calls = [];
    values = [null];
    queries = new CompletionQueries({request});
  },
  predict: (context, patch) => queries.predict(edited(context, patch)),
  retain_prediction: (context, patch) => queries.retain(edited(context, patch)),
  query(context, patch) {
    const handle = queries.query(edited(context, patch));
    return calls.find(call => call.handle === handle)?.task.id ?? -1;
  },
  request_count: () => calls.length,
  request_id: (_, index) => calls[index].task.id,
  request_key: (context, id) => copyText(context, byId(id).task.key),
  canceled: (_, id) => byId(id).task.canceled === true,
  delivered(_, id) {
    const call = byId(id);
    if (call.error) throw call.error;
    return call.delivered;
  },
  delivered_value: (_, id) => valueId(byId(id).value),
  reply(context, id, text) {
    const answer = json(context, text);
    page.workers.at(-1).reply(id, answer);
    return valueId(answer);
  },
  start_request(context, key, text) {
    request(guestString(context, key), json(context, text));
    return calls.at(-1).task.id;
  },
  posted_id: () => page.workers.at(-1).posted.at(-1).id,
}, t => {
  page = pageService(t);
}, () => {
  calls = values = queries = page = undefined;
}, checkPageOwners);
