// Async functions for Tower modules (library/js_await.tower), an extension of
// bridge.mjs: instantiate(source, {extensions: [awaits]}). It needs no feature
// of the engine beyond promises. Each call owns a context: its handle scopes
// and its pending exception stay apart from other code while it waits.
const FAILED = 0, UNDEFINED = 1;

function awaits(internals) {
  const {env, createContext, slot, put, get, fail, takeException, closeScope} = internals;
  // Runs one step of a call: to its next await, its end or a trap.
  function step(task, ok, value) {
    const outer = internals.current, context = internals.current = task.context;
    task.ok = ok;
    task.value = value;
    task.waiting = false;
    let failed = false, result;
    try {
      const handle = internals.exports.jsb_callback(task.callback, task.frame, UNDEFINED);
      if (task.waiting) return;
      if (handle === FAILED) {
        failed = true;
        result = takeException();
      } else result = get(handle);
    } catch (error) {  // a trap: the frame is lost, as Tower frames are
      failed = true;
      result = error;
    } finally {
      if (!task.waiting) while (context.marks.length) closeScope(context.marks.length, context);
      internals.current = outer;
    }
    (failed ? task.reject : task.resolve)(result);
  }
  env.jsb_await_start = (callback, frame) => {
    if (!frame) return slot(Promise.reject(new RangeError('No memory for a Tower async call')));
    const task = {callback, frame, context: createContext(), waiting: false, ok: true, value: undefined, resolve: null, reject: null};
    const promise = new Promise((resolve, reject) => { task.resolve = resolve; task.reject = reject; });
    task.context.task = task;
    task.context.marks.push(0);  // the call's own scope, closed when it ends
    step(task, true, undefined);
    return slot(promise);
  };
  // A failed value fails again when the call continues.
  env.jsb_await_begin = handle => {
    const task = internals.current.task;
    task.waiting = true;
    const value = handle === FAILED ? Promise.reject(takeException()) : Promise.resolve(get(handle));
    value.then(result => step(task, true, result), error => step(task, false, error));
  };
  env.jsb_await_end = () => {
    const task = internals.current.task, {ok, value} = task;
    task.value = undefined;
    return ok ? put(value) : fail(value);
  };
}

export {awaits};
