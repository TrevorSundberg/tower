const fieldset = document.querySelector('fieldset');
const passengers = document.querySelector('#passengers');
const price = document.querySelector('#price');
const status = document.querySelector('#status');
const fresh = document.querySelector('#fresh');
const repeat = document.querySelector('#repeat');
const rows = ['Cars needed', 'Price per car', 'Total fare'].map(name => {
  const row = document.querySelector('#row').content.firstElementChild.cloneNode(true);
  row.cells[0].textContent = name;
  document.querySelector('tbody').append(row);
  return row;
});

try {
  const response = await fetch('./fare.wasm');
  if (!response.ok) throw new Error('Could not load fare.wasm (' + response.status + ')');
  const { instance } = await WebAssembly.instantiate(await response.arrayBuffer(), {
    tower: { trap: () => { throw new Error('Tower trapped while computing the fare'); } },
  });
  const api = instance.exports;
  const session = api.fare_open();
  if (!session) throw new Error('Could not open a Tower history');
  window.addEventListener('pagehide', event => {
    if (!event.persisted) api.fare_close(session);
  });
  let previous;
  function show(cold) {
    const valid = passengers.validity.valid && price.validity.valid;
    fresh.disabled = repeat.disabled = !valid;
    if (!valid) {
      status.textContent = 'Enter one digit from 0 to 9 in each field. The last valid receipt is still displayed.';
      return;
    }
    if (!api.fare_edit(session, passengers.value.charCodeAt(0), price.value.charCodeAt(0), Number(cold))) {
      throw new Error('Tower rejected this snapshot');
    }
    const values = rows.map((_, i) => api.fare_value(session, i));
    const entries = rows.map((_, i) => api.fare_entries(session, i));
    for (const [i, row] of rows.entries()) {
      const changed = previous && previous[i] !== values[i];
      row.cells[1].textContent = (i ? '$' : '') + values[i];
      row.cells[2].textContent = entries[i] === 0 ? 'Reused · 0'
        : 'Ran · ' + entries[i] + (previous ? (changed ? ' · changed' : ' · same value') : '');
      row.classList.toggle('ran', entries[i] > 0);
      if (entries[i]) {
        for (const animation of row.getAnimations()) {
          if (animation.animationName === 'temporal-ping') {
            animation.currentTime = 0;
            animation.play();
          }
        }
      }
    }
    const mode = cold ? 'Fresh run' : previous ? 'Retained edit' : 'Initial recording';
    status.textContent = mode + ' — ' + entries.reduce((a, b) => a + b, 0) + ' callback entries.';
    previous = values;
  }
  function submit(cold) {
    try { show(cold); }
    catch (error) { fieldset.disabled = true; status.textContent = error.message; }
  }
  fieldset.disabled = false;
  for (const field of [passengers, price]) field.addEventListener('input', () => submit(false));
  repeat.addEventListener('click', () => submit(false));
  fresh.addEventListener('click', () => submit(true));
  submit(false);
} catch (error) {
  status.textContent = error.message;
}
