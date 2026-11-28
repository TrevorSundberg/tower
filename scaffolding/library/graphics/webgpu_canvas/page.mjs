import {openRgba8Canvas} from './rgba8_canvas.mjs';
const get = id => document.getElementById(id);
const canvas = document.querySelector('canvas');
const stage = get('stage'), play = get('play'), step = get('step'), full = get('full'), retry = get('retry');
export let session, latest, adapter, fullscreenResult;
let playing = true, generation = 0;

function status(event) {
  latest = event;
  if (event.state === 'adapter') {
    adapter = event.identity;
    get('adapter').textContent = adapter.description || adapter.vendor || 'Adapter identity unavailable';
  }
  if (event.state === 'submitted') {
    get('status').textContent = (playing ? 'Playing' : 'Paused') + ' · frame ' + event.frame;
    get('size').textContent = event.width + ' × ' + event.height + ' px · DPR ' + event.dpr;
  } else {
    get('status').textContent = [event.state, event.detail].filter(Boolean).join(' · ');
    if (!['adapter', 'suspended'].includes(event.state)) {
      retry.hidden = false;
      play.disabled = step.disabled = true;
    }
  }
}
async function start() {
  const ticket = ++generation;
  retry.hidden = true;
  try {
    await session?.close();
    if (ticket !== generation) return;
    playing = true;
    get('adapter').textContent = get('size').textContent = '';
    play.textContent = 'Pause';
    get('status').textContent = 'Opening WebGPU…';
    const opened = await openRgba8Canvas(canvas, new URL('./harbor.wasm', import.meta.url), event => { if (ticket === generation) status(event); },
      {forceFallbackAdapter:new URLSearchParams(location.search).get('adapter') === 'software'});
    if (ticket !== generation) { await opened.close(); return; }
    session = opened;
    play.disabled = step.disabled = false;
  } catch (error) { if (ticket === generation) status({state:'unavailable', detail:String(error)}); }
}
play.onclick = () => {
  playing = !playing;
  session.setPlaying(playing);
  play.textContent = playing ? 'Pause' : 'Play';
};
step.onclick = () => {
  playing = false;
  play.textContent = 'Play';
  session.step();
};
full.onclick = async event => {
  const trusted = event.isTrusted, activation = navigator.userActivation.isActive;
  try {
    if (document.fullscreenElement === stage) await document.exitFullscreen();
    else await stage.requestFullscreen();
    fullscreenResult = {state:document.fullscreenElement === stage ? 'entered' : 'exited', trusted, activation};
    get('notice').textContent = '';
  } catch (error) {
    fullscreenResult = {state:'denied', trusted, activation, detail:String(error)};
    get('notice').textContent = 'Fullscreen denied · ' + error.message;
  }
};
document.addEventListener('fullscreenchange', () => {
  full.textContent = document.fullscreenElement === stage ? 'Exit fullscreen' : 'Fullscreen';
});
retry.onclick = start;
window.addEventListener('pagehide', () => { generation++; session?.close().catch(console.error); });
window.addEventListener('pageshow', event => { if (event.persisted) start(); });
start();
