const fieldset = document.querySelector('fieldset');
const trip = document.querySelector('#trip');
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
    const valid = trip.validity.valid;
    fresh.disabled = repeat.disabled = !valid;
    if (!valid) {
      status.textContent = 'Enter two digits to submit a trip. The last valid receipt is still displayed.';
      return;
    }
    if (!api.fare_edit(session, trip.value.charCodeAt(0), trip.value.charCodeAt(1), Number(cold))) {
      throw new Error('Tower rejected this snapshot');
    }
    const values = rows.map((_, i) => api.fare_value(session, i));
    const entries = rows.map((_, i) => api.fare_entries(session, i));
    for (const [i, row] of rows.entries()) {
      const changed = previous && previous[i] !== values[i];
      row.cells[1].textContent = (i ? '$' : '') + values[i];
      row.cells[2].textContent = entries[i] === 0 ? 'Reused · 0'
        : 'Ran · ' + entries[i] + (previous ? (changed ? ' · changed' : ' · same value') : '');
      row.classList.toggle('execution-flash', entries[i] > 0);
      if (entries[i]) {
        for (const animation of row.getAnimations()) {
          if (animation.animationName === 'execution-flash') {
            animation.currentTime = 0;
            animation.play();
          }
        }
      }
    }
    const mode = cold ? 'Fresh run' : previous ? 'Retained edit' : 'Initial recording';
    const count = entries.reduce((a, b) => a + b, 0);
    status.textContent = mode + ' — ' + count + (count === 1 ? ' callback entry.' : ' callback entries.');
    previous = values;
  }
  function submit(cold) {
    try { show(cold); }
    catch (error) { fieldset.disabled = true; status.textContent = error.message; }
  }
  fieldset.disabled = false;
  trip.addEventListener('input', () => submit(false));
  repeat.addEventListener('click', () => submit(false));
  fresh.addEventListener('click', () => submit(true));
  submit(false);
} catch (error) {
  status.textContent = error.message;
}
