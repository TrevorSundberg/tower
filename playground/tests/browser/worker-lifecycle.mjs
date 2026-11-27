// Observe browser ownership without serializing CDP script/source/Wasm payloads.
// The existing JSON reporter links this attachment; failure traces stay enabled.
import {writeFile} from 'node:fs/promises';
import {test as base, expect} from './tower_checks.mjs';

export const test = base.extend({
  workerLifecycle: [async ({browser, checks}, use, info) => {
    const verify = checks('worker_lifecycle');
    const cdp = await browser.newBrowserCDPSession();
    const start = performance.now(), events = [], live = new Set();
    const record = (event, fields) => events.push({event, milliseconds:performance.now()-start, ...fields});
    cdp.on('Target.targetCreated', ({targetInfo}) => {
      if (targetInfo.type !== 'worker') return;
      live.add(targetInfo.targetId);
      record('created', {targetInfo});
    });
    cdp.on('Target.targetInfoChanged', ({targetInfo}) => {
      if (live.has(targetInfo.targetId)) record('changed', {targetInfo});
    });
    let finishWait;
    cdp.on('Target.targetDestroyed', ({targetId}) => {
      if (live.delete(targetId)) {
        record('destroyed', {targetId});
        if (!live.size) finishWait?.();
      }
    });
    const workers = async () => (await cdp.send('Target.getTargets')).targetInfos.filter(t => t.type === 'worker');
    let initial, unretired, remaining, observationError;
    try {
      initial = await workers();
      await cdp.send('Target.setDiscoverTargets', {discover:true});
      await verify('before use', {initial:initial.length});
      try {
        await use(); // Page/context teardown runs before this automatic fixture.
      } finally {
        unretired = live.size ? await new Promise(resolve => {
          finishWait = () => { clearTimeout(timer); resolve([...live]); };
          const timer = setTimeout(finishWait, 30_000);
        }) : [];
        finishWait = undefined;
        await verify('retirement', {unretired:unretired.length});
      }
    } finally {
      try {
        try { remaining = await workers(); }
        catch (error) { observationError = error; }
        const path = info.outputPath('worker-lifecycle.json');
        await writeFile(path, JSON.stringify({initial, events, unretired, remaining,
          observationError:observationError?.stack, durationMilliseconds:performance.now()-start}, null, 2)+'\n');
        await info.attach('worker lifecycle', {path, contentType:'application/json'});
      } finally {
        await cdp.detach();
      }
    }
    if (observationError) throw observationError;
    await verify('after teardown', {remaining:remaining.length});
    // Leave time for the CDP attachment after a full retirement wait.
  }, {auto:true, timeout:45_000}],
});
export {expect};
