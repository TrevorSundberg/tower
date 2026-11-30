// Observe the real worker message before the host receives it. Hold only one
// completed apply and deliver that same event to its original owner on release.
export function observeFareReplies() {
  const events = [];
  const gate = window.fareReplies = {events, armed:false, held:false};
  const record = (kind, owner, detail = {}) => events.push({ms:performance.now(), kind, owner, ...detail});
  let nextOwner = 0;
  window.Worker = class extends Worker {
    constructor(url, options) {
      super(url, options);
      if (!new URL(url, document.baseURI).pathname.endsWith('/temporal-project-worker.js')) return;
      const owner = ++nextOwner;
      record('open', owner);
      this.addEventListener('message', event => {
        record('receive', owner, {data:event.data});
        if (!gate.armed || event.data.action !== 'result') return;
        event.stopImmediatePropagation();
        const receive = this.onmessage;
        gate.armed = false;
        gate.held = {owner, ...event.data};
        gate.release = () => {
          record('release', owner, {id:event.data.id});
          gate.held = false;
          receive.call(this, event);
        };
      });
      const post = this.postMessage.bind(this), terminate = this.terminate.bind(this);
      this.postMessage = (data, ...rest) => {
        record('send', owner, {action:data.action, id:data.id, stdin:data.stdin});
        return post(data, ...rest);
      };
      this.terminate = () => {
        const result = terminate();
        record('terminate', owner);
        return result;
      };
    }
  };
}
