import {showExecutionRows} from '../execution-rows.mjs';

const form = document.querySelector('form');
const receipt = document.querySelector('#receipt');
const body = document.querySelector('tbody');
const input = document.querySelector('#source');
const labels = ['First byte', 'Low four bits', 'Hex digit', 'Byte count'];
let wasm, owner = 0, previous;
function release() {
  if (owner) wasm.inspector_destroy(owner);
  owner = 0; previous = undefined;
}
function apply(fresh) {
  try {
    const bytes = new TextEncoder().encode(input.value);
    if (bytes.length > wasm.inspector_capacity()) {
      receipt.textContent = 'Input exceeds the byte limit. The last valid result is still displayed.';
      return;
    }
    if (fresh) release();
    owner ||= wasm.inspector_create();
    if (!owner) throw new Error('Tower could not allocate the inspector.');
    new Uint8Array(wasm.memory.buffer).set(bytes, wasm.inspector_input(owner));
    if (!wasm.inspector_apply(owner, bytes.length)) throw new Error('Tower could not apply the image.');
    const rows = labels.map((label, i) => {
      const value = wasm.inspector_value(owner, i), entries = wasm.inspector_entries(owner, i);
      return {label, value, entries, display:i === 2 ? String.fromCharCode(value) : value};
    });
    showExecutionRows(body, rows, previous);
    const count = rows.reduce((sum, row, i) => sum + row.entries - (previous?.[i].entries ?? 0), 0);
    receipt.textContent = `${previous ? 'Retained history' : 'Fresh history'} · ${count} callback ${count === 1 ? 'entry' : 'entries'}`;
    previous = rows;
  } catch (error) {
    release(); body.replaceChildren(); receipt.textContent = error.message;
  }
}
form.onsubmit = event => { event.preventDefault(); apply(false); };
document.querySelector('#fresh').onclick = () => apply(true);
try {
  const response = await fetch('./byte_inspector.wasm');
  if (!response.ok) throw new Error(`Cannot load byte inspector (HTTP ${response.status})`);
  const {instance} = await WebAssembly.instantiate(await response.arrayBuffer(), {tower:{
    trap(pointer, offset) {
      const memory = new Uint8Array(wasm.memory.buffer);
      throw new Error(new TextDecoder().decode(memory.subarray(pointer, memory.indexOf(0, pointer))) + ' at byte ' + offset);
    },
  }});
  wasm = instance.exports;
  document.querySelector('#capacity').textContent = `Up to ${wasm.inspector_capacity()} UTF-8 bytes`;
  for (const button of form.querySelectorAll('button')) button.disabled = false;
  apply(true);
} catch (error) { receipt.textContent = error.message; }
window.addEventListener('pagehide', event => { if (!event.persisted) release(); });
