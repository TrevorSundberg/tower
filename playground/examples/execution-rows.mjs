// Counts are read from the callbacks' owner after each completed Wasm call.
export function showExecutionRows(body, rows, previous) {
  body.replaceChildren(...rows.map(({label, display, value, entries}, i) => {
    const old = previous?.[i];
    const entered = !old || old.entries !== entries;
    const state = !old ? 'Fresh' : !entered ? 'Skipped' :
      old.value === value ? 'Replayed · same value' : 'Replayed · changed';
    const row = document.createElement('tr');
    if (entered) row.className = 'execution-flash';
    const name = document.createElement('th');
    name.scope = 'row'; name.textContent = label; row.append(name);
    for (const text of [display ?? value, entries, state]) {
      const cell = document.createElement('td'); cell.textContent = text; row.append(cell);
    }
    return row;
  }));
}
