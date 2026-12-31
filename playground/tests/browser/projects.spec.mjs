import {test, expect} from './failure-diagnostics.mjs';
import {readFile} from 'node:fs/promises';
import {loadTower} from '../../src/tower-host.mjs';
import {executeWasm} from '../../src/llvm-host.mjs';
import {outputText} from './output-text.mjs';
import {newProject} from '../../src/projects.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {legacyTestFiles} from '../fixtures/legacy-test-project.mjs';
import {savedProject, downloadedProject, revealDiagnostics, expectGraphWork, expectBackendReceipts,
  observeTemporalGraph, openManualEditor, savedProjectIds, waitForAnalysis, expectMatchedOutput} from './project-helpers.mjs';

// Each case owns its browser storage, project and downloads. Keep the
// edits within each project together while other projects run independently.
test.describe.configure({mode:'parallel'});

async function edit(page,text) {
  const editor = page.getByRole('textbox',{name:'Tower source'});
  await editor.click(); await editor.press('ControlOrMeta+a'); await page.keyboard.insertText(text);
}
async function prompt(page,button,text) { page.once('dialog', d => d.accept(text)); await page.locator(button).click(); }
test.beforeEach(async({page}) => {
  await page.addInitScript(observeTemporalGraph);
  await openManualEditor(page);
});
async function expectSavedFiles(page, active, files) {
  await expect(page.locator('#filename')).toHaveText(active);
  await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
  const project = await savedProject(page);
  expect(await outputText(page, 'editor')).toBe(files.find(file => file.path === active).text);
  expect(project.active).toBe(active);
  expect(project.files).toEqual(files);
  return project;
}
async function expectLibraries(page, names) {
  const badges = page.locator('#file-tree .builtin-badge');
  await expect(badges).toHaveText(names.map(() => 'library'));
  const entries = page.locator('#file-tree button').filter({has:page.locator('.builtin-badge')});
  await expect.poll(() => entries.evaluateAll(buttons => buttons.map(button => button.dataset.path)))
    .toEqual(names.map(name => '.tower/' + name + '.tower'));
}
function recordedWrites() {
  const {revision, calls} = window.temporalGraphTrace;
  return {revision, writes:calls.filter(call => call.name === 'platform_write')};
}
async function executeProject(page, output) {
  await page.locator('#execute').click();
  await expectMatchedOutput(page, output, 'Finished · backends match', 30000);
}
async function selectStronghold(page, example) {
  await page.locator('#project-kind').selectOption('example:stronghold_' + example);
  await expect(page.locator('#filename')).toHaveText('stronghold_' + example + '.tower');
  // Rendering the new project's tree can move Execute on a phone.
  await waitForAnalysis(page);
}
async function editAndExecute(page, before, after, output) {
  const source = await outputText(page, 'editor');
  expect(source).toContain(before);
  await edit(page, source.replace(before, after));
  await executeProject(page, output);
}
async function expectConversionFailure(page, output) {
  await page.locator('#execute').click();
  await expectMatchedOutput(page, output, 'Failed · backends match', 10000);
  await expect(page.locator('#editor-error')).toHaveAttribute('title', /Numeric conversion out of range/);
}
// Use the project picker between examples on the same manual-execution page.
// Each step checks the original program and runs an edit on all three backends.
test('Stronghold control flow and exports on every backend', async ({page}) => {
  await test.step('the saved counter is editable', async () => {
    await selectStronghold(page, 'counter');
    await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
    await executeProject(page, '42\n');
    await editAndExecute(page, 'while count < 42', 'while count < 43', '43\n');
  });
  await test.step('the borrowed counter starts fresh on each outer iteration', async () => {
    await selectStronghold(page, 'void_saved_nested');
    await executeProject(page, '0\n0\n1\n0\n1\n2\n99\n');
    await editAndExecute(page, 'nested(3);', 'nested(2);', '0\n0\n1\n99\n');
  });
  await test.step('two names update the same variable', async () => {
    await selectStronghold(page, 'aliases');
    await executeProject(page, '42\n');
    await editAndExecute(page, 'combine(20)', 'combine(21)', '44\n');
  });
  await test.step('loops and branches', async () => {
    await selectStronghold(page, 'control');
    await executeProject(page, '42\n');
    await editAndExecute(page, 'count_odds(41)', 'count_odds(39)', '40\n');
  });
  await test.step('arithmetic crosses the score threshold', async () => {
    await selectStronghold(page, 'arithmetic');
    await executeProject(page, '42\n');
    await editAndExecute(page, 'score(14)', 'score(10)', '29\n');
  });
  await test.step('exports run independently of the module entry', async () => {
    await selectStronghold(page, 'exports');
    await executeProject(page, '42\n');
    await editAndExecute(page, 'show_round();', 'announce(choose_value(positive(7), 7));', '7\n');
  });
});
test('Stronghold integer boundaries and recovery on every backend', async ({page}) => {
  await test.step('the unsigned clock skips zero', async () => {
    await selectStronghold(page, 'unsigned');
    await executeProject(page, '1\n');
    await editAndExecute(page, 'next_tick(4294967295)', 'next_tick(100)', '101\n');
  });
  await test.step('checked conversion reaches the signed limit', async () => {
    await selectStronghold(page, 'conversion');
    await executeProject(page, '42\n');
    await editAndExecute(page, 'as_signed(42)', 'as_signed(2147483647)', '2147483647\n');
  });
  await test.step('range failure stops before print and recovers after an edit', async () => {
    await selectStronghold(page, 'range_error');
    await expectConversionFailure(page, '');
    await editAndExecute(page, 'signed_count(2147483648)', 'signed_count(2147483647)', '2147483647\n');
  });
  await test.step('earlier output survives a conversion failure', async () => {
    await selectStronghold(page, 'partial_output');
    await expectConversionFailure(page, '-1\ntrue\n');
    await editAndExecute(page, 'var count = 1;', 'var count = 3;', '1\nfalse\n1\n99\n');
  });
});
async function openReturningFareWorkspace(page, request) {
  const snapshot = await savedProject(page);
  const text = 'import tower; print(896);';
  Object.assign(snapshot, {id:'example:fare', name:'Temporal fare meter', stdin:'73',
    active:'fare_project.tower', files:[{path:'fare_project.tower',text}]});
  await page.evaluate(project => new Promise((resolve,reject) => {
    const open = indexedDB.open('tower-projects',1);
    open.onerror = () => reject(open.error);
    open.onsuccess = () => {
      const db = open.result, tx = db.transaction('projects','readwrite');
      tx.objectStore('projects').put(project);
      tx.onerror = () => reject(tx.error);
      tx.oncomplete = () => { db.close(); localStorage.setItem('tower-project-selected-v1',project.id); resolve(); };
    };
  }), snapshot);
  await page.reload();
  await expect(page.locator('#project-kind')).toHaveValue('example:base64');
  const catalog = await request.get('/examples.json');
  await expect(catalog).toBeOK();
  const ids = (await catalog.json()).map(p => p.id);
  for (const id of ['fare','byte_inspector','tests','shader_indirect','shader_vertex_color','shader_perspective']) {
    expect(ids).not.toContain('example:'+id);
    await expect(page.locator('#project-kind option[value="example:'+id+'"]')).toHaveCount(0);
  }
  expect((await savedProject(page)).files.map(f => f.path)).toEqual(['main.tower']);
  await expect(page.locator('#program-input')).toHaveValue('catdogx');
  return text;
}
for (const optimize of [true,false]) test('Base64 edits publish the recorded stdout changes · optimization '+optimize, {tag:optimize ? '@mobile-only' : '@desktop-only'}, async ({page,request}, info) => {
  test.setTimeout(120000);
  const fareSource = await openReturningFareWorkspace(page, request);
  expect(page.workers().filter(worker => worker.url().endsWith('/execution-worker.js'))).toHaveLength(0);
  const input = page.locator('#program-input');
  await page.locator('#build-targets summary').click();
  await page.locator('#optimize').setChecked(optimize);
  await page.locator('#build-targets summary').click();
  const graph = page.locator('#execution-output');
  const trace = [];
  let previous = '';
  const writeIds = new Map();
  async function check(text, encoded, mode, expectedChanges, replacedAt, llvmShift) {
    await input.fill(text);
    try {
      await executeProject(page,encoded);
    } catch (error) {
      await info.attach('fast-foundation.tower', {body:await page.evaluate(() => window.packedFoundation),contentType:'text/plain'});
      throw error;
    }
    await expectBackendReceipts(page);
    const receipt = JSON.parse(await graph.getAttribute('data-stream'));
    expectGraphWork(receipt,mode);
    expect(receipt).toMatchObject({bytes:encoded.length,previousBytes:previous.length});
    const ranges = calls => calls.map(call => [call.outputStart,call.outputEnd]);
    const effects = Array.from({length:encoded.length/4},(_,i) => [4*i,4*i+4]);
    expect(receipt.effects.map(w => [w.offset,w.offset+w.length])).toEqual(effects);
    const dispatch = await page.evaluate(recordedWrites);
    expect(dispatch.revision).toBe(receipt.revision);
    expect(receipt.outputCalls).toEqual(dispatch.writes);
    if (mode === 'fresh') expect(ranges(dispatch.writes)).toEqual(effects);
    expect(ranges(receipt.outputChanges)).toEqual(expectedChanges);
    const marks = await graph.locator('mark').evaluateAll(elements => elements.map(mark => ({
      text:mark.textContent, invocation:Number(mark.dataset.invocation)
    })));
    expect(marks).toEqual(expectedChanges.map(([a,b]) => ({
      text:encoded.slice(a,b),invocation:receipt.outputCalls.find(w => w.outputStart<=a && w.outputEnd>=b).id,
    })));
    for (const selector of ['#execution-output', '#fast-output', '#llvm-output']) {
      const pane = page.locator(selector);
      const stream = JSON.parse(await pane.getAttribute('data-stream'));
      const old = mode === 'fresh' ? [] : writeIds.get(selector);
      // Switching between full and padded groups can replace a write in optimized Fast and LLVM.
      // A shifted LLVM write keeps its ID and marks only the bytes it changed.
      const shift = selector === '#llvm-output' && llvmShift;
      const keep = shift ? 1 : optimize && selector !== '#execution-output' ? replacedAt : undefined;
      const ids = old.slice(0,keep ?? Math.min(old.length,effects.length));
      let changes = expectedChanges;
      if (keep !== undefined) {
        const tail = effects.slice(keep);
        if (shift) {
          const [oldStart,newStart,length] = shift;
          const occurrence = old[Math.floor(oldStart/4)];
          const ordinal = Math.floor(newStart/4);
          ids[ordinal] = occurrence;
          tail[ordinal-keep] = [newStart,newStart+length];
          expect(stream.byteChanges.filter(c => c.occurrence === occurrence)).toMatchObject([
            {oldStart,oldLength:length,newStart,newLength:length}
          ]);
        }
        changes = expectedChanges.filter(([start]) => start < keep*4).concat(tail);
      }
      expect(ranges(stream.outputChanges), selector).toEqual(changes);
      const removed = stream.outputRemovals.flatMap(range => range.effects ?? [range]);
      expect(removed.map(r => [r.start,r.end,r.occurrence]), selector).toEqual(
        old.flatMap((id,i) => ids.includes(id) ? [] : [[4*i,4*i+4,id]]));
      for (const change of stream.outputChanges) {
        const ordinal = Math.floor(change.outputStart / 4);
        expect(change.occurrence, selector).toBeGreaterThan(0);
        if (ids[ordinal] !== undefined) expect(change.occurrence, selector).toBe(ids[ordinal]);
        else expect(old, selector).not.toContain(change.occurrence);
        ids[ordinal] = change.occurrence;
      }
      expect(ids.length, selector).toBe(effects.length);
      expect(new Set(ids).size, selector).toBe(effects.length);
      expect(stream.writes, selector).toBe(ids.length);
      expect(stream.effects.map(w => [w.stream,w.offset,w.length,w.occurrence]), selector)
        .toEqual(ids.map((id,i) => [1,i*4,4,id]));
      expect(stream.effects.every(w => w.span?.file && w.span.end > w.span.start), selector).toBe(true);
      writeIds.set(selector,ids);
      await expect(pane.locator('mark.stdout-change')).toHaveText(
        changes.map(([start, end]) => encoded.slice(start, end)));
    }
    trace.push({text,encoded,receipt});
    previous=encoded;
    await expect(page.locator('#project-output')).toBeHidden();
  }
  await expect(page.locator('#project-kind option:checked')).toHaveText('Temporal Base64');
  await expect(input).toHaveValue('catdogx');
  for (const [text,mode,changes,replacedAt,llvmShift] of [
    ['catdogx','fresh',[[0,4],[4,8],[8,12]]], ['catdogxy','repair',[[9,11]]],
    ['catdogxyz','repair',[[10,12]],2], ['catdogxyz','noop',[]],
    ['catd','repair',[[5,8]],1], ['catdogxyzde01','repair',[[5,8],[8,12],[12,16],[16,20]],1,optimize && [4,16,2]],
    ['catdo','repair',[[6,8]],1,optimize && [16,4,3]], ['catdogxyz','repair',[[6,8],[8,12]],1],
    // Inserting X after cat moves ZG9n to Z3h5 in optimized LLVM. Without
    // optimization the last write moves instead, from eHl6 to eg==.
    // Undo rejoins the first eligible write, WGRv to eHl6 when optimized.
    // Check the old byte offset, new byte offset and length in both directions.
    ['catXdogxyz','repair',[[4,5],[6,8],[8,12],[12,16]],undefined,optimize ? [5,9,3] : [9,13,3]],
    ['catdogxyz','repair',[[4,5],[6,8],[8,12]],undefined,optimize ? [4,8,4] : [13,9,3]],
    ['catdigxyz','repair',[[6,7]]], ['日é','repair',[[0,4],[4,8]],1],
    ['','repair',[]], ['','noop',[]], ['x','repair',[[0,4]]],
    ['xy','repair',[[1,3]]], ['xyz','repair',[[2,4]],0],
  ]) {
    await check(text,Buffer.from(text).toString('base64'),mode,changes,replacedAt,llvmShift);
    if (text === 'catdogxy') {
      for (const id of ['execution-output','fast-output','llvm-output']) {
        await page.locator('#'+id).screenshot({path:info.outputPath(id+'-highlight.png')});
      }
    }
  }
  for (const id of ['core-instructions','fast-disassembly','wasm-disassembly']) {
    await expect(page.locator('#'+id)).not.toBeEmpty();
  }
  await expect(page.locator('#filename')).toHaveText('main.tower');
  expect((await savedProject(page)).files.map(f=>f.path)).toEqual(['main.tower']);
  const original = await outputText(page,'editor');
  const revised = original.replace('ABCDEFGHIJKLMNOPQRSTUVWXYZ','ZBCDEFGHIJKLMNOPQRSTUVWXYZ');
  expect(revised).not.toBe(original);
  await edit(page,revised);
  previous='';
  await check('abc','YWJj','fresh',[[0,4]]);
  await check('a','YQ==','repair',[[1,4]],0);
  await check('\u0000','ZZ==','repair',[[0,2]]);
  await info.attach('stream-calls.json', {body:JSON.stringify(trace),contentType:'application/json'});
  await page.locator('#earlier-projects summary').click();
  await page.getByRole('button',{name:'Temporal fare meter',exact:true}).click();
  await expect(page.locator('#program-input')).toHaveValue('73');
  expect(await outputText(page,'editor')).toBe(fareSource);
});

test('downloaded Base64 artifacts run on the ordinary host ABI', {tag:'@desktop-only'}, async ({page,request},info) => {
  await page.locator('#project-kind').selectOption('example:base64');
  await executeProject(page,'Y2F0ZG9neA==');
  const input = '猫ab', expected = Buffer.from(input).toString('base64');
  async function bytes(id) {
    const pending = page.waitForEvent('download');
    await page.locator('#'+id).click();
    const download = await pending;
    return readFile(await download.path());
  }
  for (const id of ['fast-disassembly','wasm-disassembly']) expect(await outputText(page,id)).not.toContain('tower_stream_');
  const wasm = await bytes('llvm-download');
  const imports = WebAssembly.Module.imports(await WebAssembly.compile(wasm));
  expect(imports.every(e=>!e.name.startsWith('tower_stream_'))).toBe(true);
  const signatures = {platform_read:['u32','u8*','usize'],platform_write:['u32','u8*','usize']};
  const result = await executeWasm({wasm,signatures},undefined,{stdin:input});
  expect(result).toMatchObject({status:'done',output:expected});
  const binary = await bytes('fast-download');
  const foundation = await outputText(page,'core-instructions');
  const {builtins} = await savedProject(page);
  const host = await loadTower(await (await request.get('/tower.wasm')).body(),undefined,builtins.foundation,undefined,builtins.bedrock,{tower:builtins.tower,builtins});
  function check(handle) {
    try {
      host.setStdin(handle,input);
      let run, output='';
      do { run=host.execute(handle,10000); output+=run.output; } while(run.status==='executing');
      expect(run.status).toBe('done'); expect(output).toBe(expected);
    } finally { host.destroyExecution(handle); }
  }
  try {
    check(host.compile(foundation,{pointerBytes:4}));
    check(host.loadBytecode(binary));
  } finally { host.close(); }
  await info.attach('downloaded-abi.json',{body:JSON.stringify({imports,input,expected,wasm:wasm.length,bytecode:binary.length,foundationBytes:Buffer.byteLength(foundation)}),contentType:'application/json'});
});

test('sparse writes retain their order and skip the untaken arm', {tag:'@mobile-only'}, async({page},info)=>{
  const source=await readFile(new URL('../../../scaffolding/tests/stream_repair/sparse.tower',import.meta.url),'utf8');
  const project=newProject('Sparse writes',(await savedProject(page)).builtins,[{path:'main.tower',text:source}]);
  Object.assign(project,{temporalInput:true,stdin:'A123A.'});
  await page.locator('#file').setInputFiles({name:'sparse.zip',mimeType:'application/zip',buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText('Sparse writes');
  const records=[];
  const lookup = source.indexOf('table[256');
  expect(lookup).toBeGreaterThanOrEqual(0);
  const span = [lookup,source.indexOf(';',lookup)].map(index => Buffer.byteLength(source.slice(0,index)));
  // BxxxD? changes the fill byte. The branch stays active and its lookup of D is reusable.
  for(const [input,output,lookupExecuted] of [
    ['A123A.','.B....',false],['A123D!','!B!!!!',false],
    ['B123D!','!C!!!X',true],['BxxxD?','?C???X',false],['BxxxA?','?C???A',true],
  ]){
    await page.locator('#program-input').fill(input); await executeProject(page,output);
    await expectBackendReceipts(page);
    const receipt=JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
    expectGraphWork(receipt,records.length ? 'repair' : 'fresh');
    expect(receipt.effects).toMatchObject([{stream:1,offset:0,length:6}]);
    expect(receipt.outputCalls).toMatchObject([{name:'platform_write',outputStart:0,outputEnd:6}]);
    const reached=await page.locator('#editor .cm-content').evaluate((element,[start,end])=>{
      const view=element.cmView.rootView.view;
      for(const field of view.state.facet(view.constructor.decorations)){
        if(typeof field==='function') continue;
        for(const mark=field.iter();mark.value;mark.next()){
          const attrs=mark.value.spec.attributes;
          if(Number(attrs?.['data-trace-start'])===start && Number(attrs?.['data-trace-end'])===end && attrs.title.includes('value')) return true;
        }
      }
      return false;
    },span);
    expect(reached).toBe(lookupExecuted);
    records.push({input,output,receipt});
  }
  await info.attach('sparse.json',{body:JSON.stringify(records),contentType:'application/json'});
});

test('reopen migrates only the original Base64 source pair', {tag:'@mobile-only'}, async({page})=>{
  test.setTimeout(60000);
  await page.locator('#project-kind').selectOption('example:base64');
  const one=await outputText(page,'editor');
  const split=one.indexOf('// A short read');
  expect(split).toBeGreaterThan(0);
  const legacy=[{path:'main.tower',text:one.slice(0,split-1).replace('import library.platform;','import stdin_groups;')},
    {path:'stdin_groups.tower',text:'import library.platform;\n\n'+one.slice(split)}];
  for(const edited of [false,true]){
    const old=structuredClone(legacy); if(edited)old[0].text+='\n// user change\n';
    await page.evaluate(async files=>{
      const db=await new Promise(resolve=>{const open=indexedDB.open('tower-projects',1);open.onsuccess=()=>resolve(open.result);});
      await new Promise((resolve,reject)=>{const tx=db.transaction('projects','readwrite'),store=tx.objectStore('projects'),get=store.get('example:base64');
        get.onsuccess=()=>{const saved=get.result;Object.assign(saved,{files,active:'stdin_groups.tower',stdin:'lamp'});delete saved.temporalInput;store.put(saved);};
        tx.oncomplete=resolve;tx.onerror=()=>reject(tx.error);});db.close();
    },old);
    await page.reload();
    await expect(page.locator('#program-input')).toHaveValue('lamp');
    await page.locator('#auto-execute').uncheck();
    await expect(page.locator('#filename')).toHaveText(edited?'stdin_groups.tower':'main.tower');
    const actual=await savedProject(page);
    expect(actual.files).toEqual(edited?old:[{path:'main.tower',text:one}]);
    await executeProject(page,'bGFtcA==');
    await executeProject(page,'bGFtcA==');
    expect(actual.temporalInput).toBe(true);
    expectGraphWork(JSON.parse(await page.locator('#execution-output').getAttribute('data-stream')),'noop');
    await expectBackendReceipts(page);
  }
});

test('temporal input observes ordinary reads and keeps stderr outside the stdout snapshot', {tag:'@desktop-only'}, async ({page},info) => {
  test.setTimeout(90000);
  const builtins = (await savedProject(page)).builtins;
  const project = newProject('Group effects',builtins,[{path:'main.tower',text:
    'import tower; import library.platform; import transform; var src:u8[3]; var dst:u8[4]; '+
    'var n=platform_read(0,&src[0],3); transform(&src[0],convert(usize,n),&dst[0]); '+
    'platform_write(1,&dst[0],2); platform_write(2,"!",1); platform_write(1,&dst[2],2);'},
    {path:'transform.tower',text:'import tower; export fn transform(p:u8*, n:usize, q:u8*):void { '+
      'var first=p[0]; q[0]=first; q[1]=first; q[2]=first; q[3]=first; }'}]);
  Object.assign(project,{temporalInput:true,stdin:'abc'});
  await page.locator('#file').setInputFiles({name:'effects.zip',mimeType:'application/zip',buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText('Group effects');
  await page.locator('#build-targets summary').click();
  await page.locator('#trace-source').check();
  await page.locator('#build-targets summary').click();
  const records = [];
  for (const [input,expected,mode] of [
    ['abc','aa!aa','fresh'], ['axy','aa!aa','repair'], ['bxy','bb!bb','repair'],
  ]) {
    await page.locator('#program-input').fill(input);
    await executeProject(page,expected);
    await expectBackendReceipts(page);
    const pane=page.locator('#execution-output');
    const receipt=JSON.parse(await pane.getAttribute('data-stream'));
    if (input === 'axy') {
      // transform reads only src[0], so the two changed bytes have no guest consumers.
      expect(receipt).toMatchObject({mode:'wholeProgramTemporal',executionMode:'repair',retained:true,
        newSteps:0,outputCalls:[],outputChanges:[],stdoutEdges:[]});
      expect(receipt.reusedSteps).toBeGreaterThan(0);
    } else {
      expectGraphWork(receipt,mode);
    }
    expect(receipt).toMatchObject({bytes:4,displayBytes:5});
    expect(receipt.effects.map(w=>[w.stream,w.offset,w.length])).toEqual([[1,0,2],[2,2,1],[1,3,2]]);
    const dispatch = await page.evaluate(recordedWrites);
    expect(dispatch.revision).toBe(receipt.revision);
    const stdout = receipt.effects.filter(effect => effect.stream === 1);
    expect(receipt.outputCalls).toEqual(dispatch.writes.filter(call =>
      stdout.some(effect => effect.offset === call.outputStart && effect.offset + effect.length === call.outputEnd)));
    if (mode === 'fresh') expect(dispatch.writes.map(w => [w.outputStart,w.outputEnd])).toEqual([[0,2],[2,3],[3,5]]);
    const calls = await page.locator('#trace-call option').filter({hasText:' platform_write '}).allTextContents();
    expect(calls).toEqual(dispatch.writes.map(call =>
      expect.stringContaining('output [' + call.outputStart + ', ' + call.outputEnd + ')')));
    for (const id of ['execution-output','fast-output','llvm-output']) {
      const output = page.locator('#'+id);
      await expect(output.locator('mark.stdout-change')).toHaveText(input === 'axy' ? [] : [expected.slice(0,2),expected.slice(3,5)]);
      await expect(output.locator('mark.stderr-change')).toHaveText(mode === 'fresh' ? ['!'] : []);
      if (mode === 'fresh') {
        const changed = JSON.parse(await output.getAttribute('data-stream')).outputChanges;
        const write = changed.find(change => change.stream === 2);
        expect(write).toMatchObject({outputStart:2,outputEnd:3});
        await expect(output.locator('mark.stderr-change')).toHaveAttribute('data-occurrence',String(write.occurrence));
      }
    }
    records.push({input,expected,calls,receipt});
  }
  await page.locator('#file-tree button[data-path="transform.tower"]').click();
  const edited = (await outputText(page,'editor')).replaceAll('first','tower_stream_saved');
  await edit(page,edited);
  await executeProject(page,'bb!bb');
  expectGraphWork(JSON.parse(await page.locator('#execution-output').getAttribute('data-stream')),'fresh');
  await expectBackendReceipts(page);
  await info.attach('stdout-stderr.json',{body:JSON.stringify(records),contentType:'application/json'});
});

test('temporal repair follows a relocated output pointer', {tag:'@mobile-only'}, async ({page}) => {
  const project = newProject('Relocated output',(await savedProject(page)).builtins,[{path:'main.tower',text:
    'import tower; import library.platform; import transform; var choice:u8; var m:u8[10]; '+
    'platform_read(0,&choice,1); m[4]=97; m[9]=98; var dest=&m[0]; if choice==98 { dest=&m[5]; } '+
    'transform(&m[4],1,dest); platform_write(1,dest,4);'},
    {path:'transform.tower',text:'import tower; export fn transform(p:u8*, n:usize, q:u8*):void { '+
      'var v=q[4]; q[0]=v; q[1]=v; q[2]=v; q[3]=v; }'}]);
  Object.assign(project,{temporalInput:true,stdin:'a'});
  await page.locator('#file').setInputFiles({name:'relocation.zip',mimeType:'application/zip',buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText('Relocated output');
  for (const [input,expected] of [['a','aaaa'],['b','bbbb']]) {
    await page.locator('#program-input').fill(input);
    await executeProject(page,expected);
    expectGraphWork(JSON.parse(await page.locator('#execution-output').getAttribute('data-stream')),input === 'a' ? 'fresh' : 'repair');
    await expectBackendReceipts(page);
  }
});

test('projects own folders, built-ins, undo, links and execution state',async({page,request},info) => {
  // This workflow waits for all three backends after rename, import and reload.
  test.setTimeout(60000);
  await expect(page.locator('#example-kind')).toHaveCount(0);
  const catalog = await request.get('/examples.json');
  await expect(catalog).toBeOK();
  const exampleIds = (await catalog.json()).map(project => project.id);
  expect(exampleIds).toEqual(expect.arrayContaining(['example:match', 'example:collections', 'example:stdin', 'example:script_import', 'example:stronghold_counter',
    'example:base64', 'example:pong']));
  for (const retired of ['example:tests','example:fare','example:byte_inspector']) expect(exampleIds).not.toContain(retired);
  expect(new Set(exampleIds).size).toBe(exampleIds.length);
  const options = page.locator('#project-kind option');
  await expect.poll(() => options.evaluateAll(items => items.map(option => option.value).sort()))
    .toEqual([...exampleIds, 'tower:compiler'].sort());
  expect(await savedProject(page, 'tower:compiler')).toBeUndefined();
  const lesson = {path:'foreach.tower', text:await (await request.get('/foreach.tower')).text()};
  await expectSavedFiles(page, lesson.path, [lesson]);
  await expectLibraries(page, ['bedrock']);
  const editedLesson = {...lesson, text:'import foundation; print(13);'};
  await edit(page, editedLesson.text);
  await expectSavedFiles(page, lesson.path, [editedLesson]);
  const foundationLibraries = ['bedrock', 'foundation_syntax', 'types', 'foundation'];
  await expectLibraries(page, foundationLibraries);
  const movedLesson = {...editedLesson, path:'lessons/foreach.tower'};
  await prompt(page, '#rename-file', movedLesson.path);
  await expectSavedFiles(page, movedLesson.path, [movedLesson]);
  await expectLibraries(page, foundationLibraries);
  await executeProject(page, '13\n');
  const editor = page.getByRole('textbox', {name:'Tower source'});
  await editor.press('ControlOrMeta+z');
  await expectSavedFiles(page, movedLesson.path, [{...lesson, path:movedLesson.path}]);
  await prompt(page, '#rename-file', lesson.path);
  await expectSavedFiles(page, lesson.path, [lesson]);
  await expectLibraries(page, ['bedrock']);

  const main = {path:'main.tower', text:'import tower; import src.math; print(answer());'};
  const math = {path:'src/math.tower', text:'import tower; fn answer(): i32 { return 42; }'};
  await prompt(page,'#new-project','Ocean');
  await edit(page,main.text);
  await prompt(page,'#new-file',math.path);
  await edit(page,math.text);
  await expectSavedFiles(page, math.path, [main, math]);
  await executeProject(page, '42\n');

  const bedrock = await readFile(new URL('../../../scaffolding/bedrock.tower', import.meta.url), 'utf8');
  const customBedrock = '// Ocean built-in\n' + bedrock;
  await edit(page, math.text.replace('42', '43'));
  await page.locator('[data-path=".tower/bedrock.tower"]').click();
  await edit(page, customBedrock);
  await page.locator('[data-path="src/math.tower"]').click();
  await editor.press('ControlOrMeta+z');
  const ocean = await expectSavedFiles(page, math.path, [main, math]);
  expect(ocean.builtins.bedrock).toBe(customBedrock);
  await page.locator('[data-path=".tower/bedrock.tower"]').click();

  // A valid empty archive lets the same link input accompany a real guest run.
  const archive = Buffer.from('!<arch>\n');
  await page.locator('#link-input').setInputFiles({name:'ocean.a',mimeType:'application/octet-stream',buffer:archive});
  await expect(page.locator('#link-files')).toHaveAttribute('title','ocean.a');
  await page.locator('#project-kind').selectOption('example:execution');
  await page.locator('[data-path=".tower/bedrock.tower"]').click();
  await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
  const execution = await savedProject(page);
  expect(await outputText(page, 'editor')).toBe(bedrock);
  expect(execution.builtins.bedrock).toBe(bedrock);
  expect(execution.links).toEqual({});
  const exampleBedrock = '// Example edit\n' + bedrock;
  await edit(page, exampleBedrock);
  await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
  await expect(page.locator('#execution-output')).toBeEmpty();
  await page.locator('#project-kind').selectOption(ocean.id);
  await expect(page.locator('#filename')).toHaveText('bedrock.tower');
  expect(await outputText(page, 'editor')).toBe(customBedrock);
  await page.locator('[data-path="src/math.tower"]').click();
  await expectSavedFiles(page, math.path, [main, math]);
  await page.reload();
  await expect(page.locator('#project-kind')).toHaveValue(ocean.id);
  const restored = await expectSavedFiles(page, math.path, [main, math]);
  expect(restored.builtins.bedrock).toBe(customBedrock);
  expect(restored.links).toEqual({'ocean.a':new Uint8Array(archive)});
  await expect(page.locator('#link-files')).toHaveAttribute('title','ocean.a');
  await expect(page.locator('#file-tree details[data-path="src"] button[aria-current="true"]')).toHaveAttribute('data-path',math.path);
  await executeProject(page, '42\n');
  await page.screenshot({path:`../build/projects-${info.project.name}.png`});
  expect(await page.evaluate(()=>document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  await page.locator('#project-kind').selectOption('example:execution');
  await expect(page.locator('#filename')).toHaveText('bedrock.tower');
  expect(await outputText(page, 'editor')).toBe(exampleBedrock);
  await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
  const reopened = await savedProject(page);
  expect(reopened.baseline.bedrock).toBe(bedrock);
  expect(reopened.builtins.bedrock).toBe(exampleBedrock);
});
test('whole project ZIP imports large files and exports every file and link input', {tag:'@desktop-only'}, async({page}) => {
  const builtins = {bedrock:await (await page.request.get('/bedrock.tower')).text(), foundation:await (await page.request.get('/foundation.tower')).text()};
  const project = newProject('Large',builtins,[{path:'main.tower',text:'print(7);'},{path:'assets/large.txt',text:'snow 雪\n'.repeat(900000)}]);
  project.links['sample.o'] = Uint8Array.of(1,2,255);
  await page.locator('#file').setInputFiles({name:'Large.zip',mimeType:'application/zip',buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText('Large');
  await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
  expect((await savedProject(page)).files[1].text.length).toBe(project.files[1].text.length);
  await page.reload(); await expect(page.locator('#file-tree')).toContainText('large.txt');
  const pending = page.waitForEvent('download'); await page.locator('#save').click();
  const download = await pending; expect(download.suggestedFilename()).toBe('Large.zip');
  const exported = await downloadedProject(download);
  expect(exported.files).toEqual(project.files); expect(exported.links).toEqual(project.links);
});
test('switching projects cancels an infinite loop and discards stale output', {tag:'@mobile-only'}, async({page}) => {
  test.setTimeout(60000);
  await edit(page,'import tower; print(17); loop {}'); await page.locator('#execute').click();
  await expect(page.locator('#execution-output')).toHaveJSProperty('textContent', '17\n', {timeout:30000});
  await page.locator('#project-kind').selectOption('example:execution');
  await expect(page.locator('#filename')).toHaveText('execution.tower');
  await expect(page.locator('#execution-output')).toBeEmpty();
  await waitForAnalysis(page);
  await executeProject(page, '15\n16\n');
});
test('errors in another project file are named without marking the active source', {tag:'@desktop-only'}, async({page}) => {
  await prompt(page,'#new-project','Errors');
  await prompt(page,'#new-file','lib/bad.tower'); await edit(page,'import tower; var bad: i32 = true;');
  await page.locator('[data-path="main.tower"]').click(); await edit(page,'import tower; import lib.bad; print(42);'); await page.locator('#execute').click();
  await expect(page.locator('#error-message')).toContainText('lib/bad.tower');
  await expect(page.locator('.tw-inline-error')).toHaveCount(0);
});
test('file moves, rename and delete persist, and invalid paths keep the project intact', {tag:'@mobile-only'}, async({page}) => {
  // Five successful executions, a missing import and two cold reloads.
  test.setTimeout(90_000);
  const main = {path:'main.tower', text:'import tower; import src.second; print(1);'};
  const second = {path:'src/second.tower', text:'import tower; print(2);'};
  const renamed = {...second, path:'lib/second.tower'};
  const fixture = newProject('Files', (await savedProject(page)).builtins, [main, second]);
  fixture.active = second.path;
  await page.locator('#file').setInputFiles({name:'files.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(fixture).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText('Files');
  const files = await expectSavedFiles(page, second.path, [main, second]);
  await executeProject(page, '2\n1\n');
  await page.locator('#move-file-up').click();
  await expectSavedFiles(page, second.path, [second, main]);
  await executeProject(page, '2\n');

  await prompt(page,'#rename-file',renamed.path);
  await expectSavedFiles(page, renamed.path, [renamed, main]);
  await waitForAnalysis(page);
  await prompt(page,'#new-file','../escape.tower');
  await expect(page.locator('#error-message')).toContainText('relative file path');
  await expectSavedFiles(page, renamed.path, [renamed, main]);
  await page.reload();
  await expect(page.locator('#project-kind')).toHaveValue(files.id);
  await expectSavedFiles(page, renamed.path, [renamed, main]);
  await waitForAnalysis(page);
  await executeProject(page, '2\n');

  await page.locator('[data-path="main.tower"]').click();
  await page.locator('#move-file-up').click();
  await expectSavedFiles(page, main.path, [main, renamed]);
  await page.locator('#execute').click();
  await expect(page.locator('#execution-status')).toContainText('Failed');
  await expect(page.locator('#execution-error')).toHaveText('main.tower: Cannot read imported module: src/second');
  await expect(page.locator('#execution-output')).toBeEmpty();
  const repaired = {...main, text:'import tower; import lib.second; print(1);'};
  await edit(page,repaired.text);
  await expectSavedFiles(page, main.path, [repaired, renamed]);
  await executeProject(page, '2\n1\n');

  const standalone = {...main, text:'import tower; print(1);'};
  await edit(page,standalone.text);
  await page.locator('[data-path="lib/second.tower"]').click();
  page.once('dialog',d=>d.accept()); await page.locator('#delete-file').click();
  await expectSavedFiles(page, main.path, [standalone]);
  await page.reload();
  await expect(page.locator('#project-kind')).toHaveValue(files.id);
  await expectSavedFiles(page, main.path, [standalone]);
  await waitForAnalysis(page);
  await executeProject(page, '1\n');
});
test('pending link-file reads cannot leak into a different project', {tag:'@desktop-only'}, async({page}) => {
  await page.evaluate(() => {
    const original = File.prototype.arrayBuffer;
    File.prototype.arrayBuffer = async function() { await new Promise(resolve=>window.releaseLink=resolve); return original.call(this); };
  });
  await page.locator('#link-input').setInputFiles({name:'sample.o',mimeType:'application/octet-stream',buffer:Buffer.from([1,2,3])});
  await page.locator('#project-kind').selectOption('example:execution');
  await page.evaluate(()=>window.releaseLink());
  await expect(page.locator('#link-files')).toHaveText('Link files');
  expect((await savedProject(page)).links).toEqual({});
});
test('a first visit saves only the examples that were opened', {tag:'@desktop-only'}, async({page}) => {
  // The first document of this browser store has opened the default example.
  const picker = page.locator('#project-kind'), first = await picker.inputValue(), second = 'example:memory';
  expect(await picker.locator('option').count()).toBeGreaterThan(20);
  await expect.poll(() => savedProjectIds(page)).toEqual([first]);
  const {builtins, baseline} = await savedProject(page);
  expect(baseline).toEqual(builtins);
  const stock = await outputText(page, 'editor');
  await picker.selectOption(second);
  await expect(page.locator('#filename')).toHaveText('memory.tower');
  await expect.poll(async () => (await savedProjectIds(page)).sort()).toEqual([first, second].sort());
  await edit(page, 'print(77);');
  await expect(page.locator('#project-storage')).toHaveText('Saved in browser');

  await page.reload();
  await expect(picker).toHaveValue(second);
  await expect.poll(() => outputText(page, 'editor')).toBe('print(77);');
  expect((await savedProjectIds(page)).sort()).toEqual([first, second].sort());
  await picker.selectOption(first);
  await expect.poll(() => outputText(page, 'editor')).toBe(stock);
  await picker.selectOption('example:increment');
  await expect(page.locator('#filename')).toHaveText('increment.tower');
  await expect.poll(async () => (await savedProjectIds(page)).sort()).toEqual([first, second, 'example:increment'].sort());
  expect((await savedProject(page)).files[0].text).toBe(await outputText(page, 'editor'));
});
test('storage errors are visible and project download remains available', {tag:'@mobile-only'}, async({page}) => {
  await page.evaluate(() => { IDBObjectStore.prototype.put = function() { throw new DOMException('Storage full','QuotaExceededError'); }; });
  await edit(page,'print(99);');
  await expect(page.locator('#project-storage')).toContainText('Not saved');
  const pending = page.waitForEvent('download'); await page.locator('#save').click();
  expect((await downloadedProject(await pending)).files[0].text).toBe('print(99);');
});

async function openImportProject(page, name, files) {
  const project = newProject(name, (await savedProject(page)).builtins, files);
  await page.locator('#file').setInputFiles({name:name + '.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText(name);
  await page.locator('#auto-execute').check();
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match', {timeout:30000});
}

test('duplicate dotted imports execute once and track dependency edits from an import-only entry', {tag:'@module-resolution'}, async({page}) => {
  await openImportProject(page, 'Dotted imports', [
    {path:'main.tower', text:'import tower; import math.answer; import math.answer;'},
    {path:'math/answer.tower', text:'import tower; print(7); fn answer(): i32 { return 42; }'},
  ]);
  await expect(page.locator('#execution-output')).toHaveText('7\n');
  await expect(page.locator('#llvm-output')).toHaveText('7\n');
  const source = page.locator('#editor .cm-content');
  await expect(source.locator('.tw-identifier').filter({hasText:/^tower$/})).toHaveCount(1);
  // Both written imports retain highlighting even though the module runs once.
  await expect(source.locator('.tw-identifier').filter({hasText:/^math$/})).toHaveCount(2);
  await expect(source.locator('.tw-keyword').filter({hasText:/^import$/})).toHaveCount(3);
  await expect(source.locator('.tw-keyword,.tw-rule').filter({hasText:/^(tower|math|answer)$/})).toHaveCount(0);
  const colors = await source.evaluate(root => {
    const find = (selector,text) => [...root.querySelectorAll(selector)].find(el=>el.textContent===text);
    return [getComputedStyle(find('.tw-keyword','import')).color,getComputedStyle(find('.tw-identifier','tower')).color];
  });
  expect(colors[0]).not.toBe(colors[1]);
  await page.locator('[data-path="math/answer.tower"]').click();
  await edit(page,'import tower; print(8); fn answer(): i32 { return 43; }');
  await expect(page.locator('#execution-output')).toHaveText('8\n');
  await expect(page.locator('#llvm-output')).toHaveText('8\n');
  await page.locator('[data-path="main.tower"]').click();
  await expect(page.locator('#execution-output')).toHaveText('8\n');
  await expect(page.locator('#llvm-output')).toHaveText('8\n');
  await edit(page,'import tower; import math.answer; import math.answer; print(answer());');
  await expect(page.locator('#execution-output')).toHaveText('8\n43\n');
  await expect(page.locator('#llvm-output')).toHaveText('8\n43\n');
  await page.locator('[data-path="math/answer.tower"]').click();
  await edit(page,'import tower; print(9); fn answer(): i32 { return 44; }');
  await expect(page.locator('#execution-output')).toHaveText('9\n44\n');
  await expect(page.locator('#llvm-output')).toHaveText('9\n44\n');
});

test('module aliases isolate names and dependency edits update both backends', {tag:'@module-resolution'}, async({page}) => {
  await openImportProject(page, 'Module scopes', [
    {path:'main.tower', text:'import tower; import left.tools as left; import right.tools as right; print(left.answer()); print(right.answer());'},
    {path:'left/tools.tower', text:'import tower; fn answer(): i32 { return hidden(); } fn hidden(): i32 { return 20; }'},
    {path:'right/tools.tower', text:'import tower; fn answer(): i32 { return hidden(); } fn hidden(): i32 { return 22; }'},
  ]);
  await expect(page.locator('#execution-output')).toHaveText('20\n22\n');
  await expect(page.locator('#llvm-output')).toHaveText('20\n22\n');
  await expect(page.locator('#editor .tw-keyword').filter({hasText:/^as$/})).toHaveCount(2);
  await expect(page.locator('#editor .tw-keyword,.tw-rule').filter({hasText:/^(left|right)$/})).toHaveCount(0);
  await page.locator('[data-path="left/tools.tower"]').click();
  await edit(page,'import tower; fn answer(): i32 { return hidden(); } fn hidden(): i32 { return 21; }');
  await expect(page.locator('#execution-output')).toHaveText('21\n22\n');
  await expect(page.locator('#llvm-output')).toHaveText('21\n22\n');
  await page.locator('[data-path="main.tower"]').click();
  await edit(page,'import tower; import left.tools as left; print(answer());');
  await revealDiagnostics(page);
  await expect(page.locator('#execution-status')).toContainText('Failed');
  await expect(page.locator('#execution-error')).toContainText("Unknown function 'answer'");
  await expect(page.locator('#execution-output')).toBeEmpty();
});

test('the picker retires the stock Tests fixture and keeps a saved edit', {tag:'@desktop-only'}, async ({page, request}) => {
  const compiler = 'tower:compiler', picker = page.locator('#project-kind');
  const held = Promise.withResolvers(), release = Promise.withResolvers();
  let downloads = 0;
  await page.context().route('**/compiler/project.json', async route => {
    if (route.request().method() === 'GET') {
      if (++downloads === 1) return route.fulfill({status:503});
      if (downloads === 2) {
        held.resolve();
        await release.promise;
        return route.fulfill({json:{files:[{path:'late.tower',text:'print(7);'}]}});
      }
    }
    await route.continue();
  });
  const catalog = await request.get('/examples.json');
  await expect(catalog).toBeOK();
  const ids = [...(await catalog.json()).map(project => project.id), 'tower:compiler'];
  const files = await legacyTestFiles();
  const id = 'example:tests', options = page.locator('#project-kind option');
  async function reopen() {
    await page.evaluate(({id,files}) => new Promise((resolve, reject) => {
      const request = indexedDB.open('tower-projects', 1);
      request.onerror = () => reject(request.error);
      request.onsuccess = () => {
        const db = request.result;
        const transaction = db.transaction('projects', 'readwrite');
        const store = transaction.objectStore('projects');
        const template = store.get('example:foreach');
        template.onsuccess = () => {
          const {builtins} = template.result;
          store.put({version:1, id, name:'Tests', files, active:files[0].path, links:{}, builtins, baseline:builtins});
        };
        transaction.onabort = () => { db.close(); reject(transaction.error); };
        transaction.oncomplete = () => {
          db.close();
          localStorage.setItem('tower-project-selected-v1', id);
          resolve();
        };
      };
    }), {id, files});
    await page.reload();
  }
  await reopen();
  await expect(page.locator('#project-kind')).toHaveValue('example:foreach');
  await expect.poll(() => options.evaluateAll(items => items.map(option => option.value).sort())).toEqual(ids.sort());

  files[0].text += '\n// Saved project edit\n';
  await reopen();
  await expect(page.locator('#project-kind')).toHaveValue(id);
  await expect.poll(() => options.evaluateAll(items => items.map(option => option.value).sort())).toEqual([...ids, id].sort());
  await expect.poll(() => outputText(page, 'editor')).toBe(files[0].text);
  await expect(page.getByRole('button', {name:'Run tests', exact:true})).toHaveCount(0);

  await test.step('only a successful compiler selection can replace the saved project', async () => {
    expect(downloads).toBe(0);
    await picker.selectOption(compiler);
    await expect(page.locator('#compiler-open')).toContainText('Could not open');
    await expect(picker).toHaveValue(id);
    try {
      await picker.selectOption(compiler);
      await held.promise;
      await expect(picker).toHaveAttribute('aria-busy','true');
      await picker.selectOption(id);
    } finally {
      release.resolve();
    }
    await expect(page.locator('#compiler-open')).toBeHidden();
    expect(await outputText(page, 'editor')).toBe(files[0].text);
    expect(await savedProject(page,compiler)).toBeUndefined();
    await picker.selectOption(compiler);
    await expect(page.locator('#compiler-controls')).toBeVisible();
    await expect(page.locator('#filename')).toHaveText('units/compiler_parser_nodes.tower');
    await picker.selectOption(id);
    await expect.poll(() => outputText(page, 'editor')).toBe(files[0].text);
    await picker.selectOption(compiler);
    await expect(page.locator('#compiler-controls')).toBeVisible();
    expect(downloads).toBe(3);
  });
});
