import {readFile} from 'node:fs/promises';
import {test, expect} from './failure-diagnostics.mjs';
import {builtins} from '../compiler-fixtures.mjs';

// These pages have a worker and no editor, so nobody gives the worker threads.
test.use({ownContext: true});

const moduleText = path => readFile(new URL('../../../scaffolding/' + path, import.meta.url), 'utf8');
const platform = {path:'.tower/library/platform.tower',text:await moduleText('library/platform.tower')};
const source = await moduleText('tests/whole_program_bulk_expression_fixture.tower');

for (const pointerBytes of [4,8]) {
  test('Graph worker inspects only displayed opcode results, guest bytes ' + pointerBytes, {tag:'@desktop-only'}, async ({page}, info) => {
    await page.goto('/builtins.json');
    await page.evaluate(() => { window.graphWorker = new Worker('./execution-worker.js', {type:'module'}); });
    const send = message => page.evaluate(message => new Promise((resolve,reject) => {
      const worker = window.graphWorker;
      worker.onerror = event => reject(Error(event.message));
      worker.onmessage = ({data}) => {
        if (data.id !== message.id) return;
        if (data.ready) worker.postMessage({id:data.id,command:'execute'});
        else if (data.result || data.error || data.opcodePage) resolve(data);
      };
      worker.postMessage(message);
    }), message);
    const files = [{path:'main.tower',text:source}];
    const request = {backend:'interpreter',wholeProgramTemporal:true,streamKey:'worker ABI',
      entry:'main.tower',files,drive:[...files,platform],builtins,pointerBytes};
    const input = (id, stdin, displayedStreamId) => send({...request,id,stdin,displayedStreamId,graphTemporalVersion:2});
    const inspect = (revision,table,first,count) => send({id:revision,command:'inspectGraphOpcodes',
      sourceRevision:1,displayedStreamId:revision,table,first,count});
    const base = '(2+3)*(7-4)';
    const evidence = [];
    try {
      const fresh = await send({...request,id:1,stdin:base});
      expect(fresh.result?.output, fresh.error).toBe('15\n');
      expect(fresh.opcodeReceipt).toMatchObject({backend:'graph',version:2,revision:1,input:1,mode:'fresh'});
      expect((await inspect(1,'rows',0,129)).error).toBe('Invalid opcode page');
      const first = (await inspect(1,'rows',0,128)).opcodePage;
      expect(first).toMatchObject({version:2,sourceRevision:1,displayedStreamId:1,table:'rows',first:0});
      expect(first.items).toHaveLength(128);
      const second = (await inspect(1,'rows',128,1)).opcodePage;
      expect(second.items[0].id).toBe(first.items.at(-1).id+1);
      const edge = (await inspect(1,'edges',0,1)).opcodePage.items[0];
      expect(edge.producer).toBeLessThan(edge.consumer);
      evidence.push({fresh:fresh.opcodeReceipt,first:first.items[0],second:second.items[0],edge});

      const left = await input(2,'(2+8)*(7-4)',1);
      expect(left.result?.output, left.error).toBe('30\n');
      expect(left.opcodeReceipt).toMatchObject({backend:'graph',version:2,revision:1,input:2,mode:'repair',changedInputBytes:1});
      expect(left.stream.previousRevision).toBe(1);
      const dispatchPage = (await inspect(2,'dispatches',0,512)).opcodePage;
      const dispatch = dispatchPage.items;
      expect(dispatch.length).toBeGreaterThan(0);
      expect(dispatch.length).toBe(left.opcodeReceipt.reexecuted);
      expect(left.trace.calls.map(call=>call.name)).toContain('evaluate_left');
      expect(left.trace.calls.map(call=>call.name)).not.toContain('evaluate_right');
      expect((await inspect(1,'rows',0,128)).opcodePage).toEqual(first);
      expect(left.opcodeReceipt.writes).toHaveLength(1);
      const [write] = left.opcodeReceipt.writes;
      const writePage = async revision => (await inspect(revision,'rows',write.occurrence-1,1)).opcodePage;
      const acknowledgedWrite = await writePage(2);
      expect(acknowledgedWrite.items).toMatchObject([{id:write.occurrence,source:write.span,value:'30'}]);
      evidence.push({left:left.opcodeReceipt,dispatch,acknowledgedWrite});

      // A completed preview can arrive after the display has moved on.
      const unseen = await input(3,'(2+8)*(7-2)',2);
      expect(unseen.result?.output, unseen.error).toBe('50\n');
      expect((await inspect(3,'dispatches',0,512)).opcodePage.items).toHaveLength(unseen.opcodeReceipt.reexecuted);
      expect((await writePage(3)).items).toMatchObject([{id:write.occurrence,value:'50'}]);
      expect(await writePage(2)).toEqual(acknowledgedWrite);
      // The fixture has no division. Its parser now takes a branch this
      // history never ran and traps. The trap is the repaired revision's result.
      const trapped = await input(4,'(2+8)/(7-4)',2);
      expect(trapped.error, trapped.error).toBeUndefined();
      expect(trapped.result).toMatchObject({status:'error'});
      expect(trapped.result.error).toContain('Unexpected expression token');
      expect(trapped.opcodeReceipt).toMatchObject({backend:'graph',version:2,input:4,mode:'repair',
        trap:{message:'Unexpected expression token'}});
      const rejection = {version:2,sourceRevision:1,acceptedRevision:2};
      expect((await inspect(3,'rows',0,1)).error).toContain('No matching displayed');
      expect((await inspect(2,'dispatches',0,512)).opcodePage).toEqual(dispatchPage);
      const retainedWrite = await writePage(2);
      expect(retainedWrite).toEqual(acknowledgedWrite);
      const unsupported = await send({...request,id:5,stdin:base,displayedStreamId:2,graphTemporalVersion:1});
      expect(unsupported.error).toBe('Unsupported Graph temporal version');
      const oversized = await input(6,'x'.repeat(65537),2);
      expect(oversized.error).toContain('input limit');
      expect(oversized.graphInputRejected).toEqual(rejection);
      const uploadLimit = await input(7,'x'.repeat(8*1024*1024+1),2);
      expect(uploadLimit.error).toContain('8 MiB');
      expect(uploadLimit.graphInputRejected).toEqual(rejection);
      const stale = await input(8,base,1);
      expect(stale.error).toBe('No matching displayed Graph input revision');
      const same = await input(9,'(2+8)*(7-4)',2);
      expect(same.result?.output, same.error).toBe('30\n');
      expect(same.opcodeReceipt).toMatchObject({backend:'graph',version:2,revision:1,input:9,mode:'noop',reexecuted:0});
      expect(same.opcodeReceipt.writes).toEqual(left.opcodeReceipt.writes);
      expect(same.stream.previousRevision).toBe(2);
      expect(same.trace.rows).toEqual([]);
      expect(same.stream.stdoutEdges).toEqual([]);
      expect((await inspect(9,'dispatches',0,1)).opcodePage.items).toEqual([]);
      evidence.push({unseen:unseen.opcodeReceipt,trapped:trapped.opcodeReceipt,retainedWrite,unsupported,oversized,same:same.opcodeReceipt});
    } finally {
      await page.evaluate(() => window.graphWorker.terminate());
      await info.attach('worker-receipts', {body:JSON.stringify(evidence),contentType:'application/json'});
    }
  });
}
