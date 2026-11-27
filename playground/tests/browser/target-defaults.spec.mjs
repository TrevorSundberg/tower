import {readSource} from './read_source.mjs';
import {readFile} from 'node:fs/promises';
import {test} from './tower_checks.mjs';

test.use({storageState:{cookies:[], origins:[]}});

test('fresh Mac hints select its platform plus Wasm and preserve subsequent native choices', async ({scenario, page}) => {
  await scenario('target_defaults_mac', {
    'install Mac hints': () => page.addInitScript(() => {
      Object.defineProperty(navigator,'platform',{value:'MacIntel'});
      Object.defineProperty(navigator,'userAgentData',{value:{platform:'macOS',getHighEntropyValues:async()=>({architecture:'arm',bitness:'64'})}});
    }),
  });
});

test('unknown browser falls back to Windows x64 and unavailable mobile ABI uses WebAssembly', async ({scenario, page}) => {
  await scenario('target_defaults_fallback', {
    'install fallback hints': () => page.addInitScript(() => {
      Object.defineProperty(navigator,'platform',{value:''});
      Object.defineProperty(navigator,'userAgent',{value:''});
      Object.defineProperty(navigator,'userAgentData',{value:location.search.includes('mobile') ?
        {platform:'Android',getHighEntropyValues:async()=>({architecture:'arm',bitness:'64'})} : undefined});
    }),
  });
});

test('pre-update saved selections cannot override Windows plus Wasm defaults', async ({scenario, page}) => {
  await scenario('target_defaults_windows', {
    'install saved Windows selections': () => page.addInitScript(() => {
      Object.defineProperty(navigator,'userAgentData',{value:{platform:'Windows',getHighEntropyValues:async()=>({architecture:'x86',bitness:'64'})}});
      localStorage.setItem('tower-build-targets-v1',JSON.stringify({wasm:true,x86:true,arm:false}));
      localStorage.setItem('tower-build-targets-v2',JSON.stringify({wasm:true,windows:true,linux:true,'linux-arm':true,mac:true,'mac-arm':true}));
    }),
  });
});

test('a single selected native profile fetches no sibling platform runtimes', async ({scenario, page}) => {
  test.setTimeout(60000);
  const requests = [];
  let artifact, elf;
  await scenario('target_defaults_single_runtime', {
    'install Linux selection': path => page.addInitScript(source => {
      localStorage.setItem('tower-build-targets-v3',JSON.stringify({linux:true}));
      localStorage.setItem('tower-playground-source-v1', source);
    }, readSource(path)),
    'record requests': () => page.on('request', request => requests.push(request.url())),
    'target requests': () => requests.filter(url => url.includes('/targets/')).map(url => url.split('/').pop()),
    download: async selector => {
      [artifact] = await Promise.all([page.waitForEvent('download'), page.locator(selector).click()]);
    },
    suggestedFilename: () => artifact.suggestedFilename(),
    'read download': async () => { elf = await readFile(await artifact.path()); },
    'ELF identification': () => [...elf.subarray(0, 6)],
    'ELF machine': () => elf.readUInt16LE(18),
    'target workers': () => page.workers().filter(worker => worker.url().includes('target-worker')),
  });
});
