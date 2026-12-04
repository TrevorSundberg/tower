import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {attachCanvasInput as newer} from './new.mjs';
import {attachCanvasInput as older} from './old.mjs';

async function setup(version, attach) {
    const {instance} = await WebAssembly.instantiate(
        await readFile(new URL(version + '.wasm', import.meta.url)),
        {tower: {trap() { throw Error('Wasm trap'); }}},
    );
    const guest = instance.exports;
    const doc = new EventTarget();
    const win = doc.defaultView = new EventTarget();
    const canvas = new EventTarget();
    const other = new EventTarget();
    const life = new AbortController();
    let transform = 1;
    Object.assign(canvas, {
        ownerDocument: doc, style: {}, getAttribute: () => null, removeAttribute() {},
        clientLeft: 0, clientTop: 0, offsetWidth: 200, offsetHeight: 100,
        clientWidth: 200, clientHeight: 100,
        getBoundingClientRect: () => ({left: 8, top: 8, width: 200 * transform, height: 100 * transform}),
    });
    win.performance = performance;
    win.getComputedStyle = () => ({paddingLeft: '0', paddingRight: '0', paddingTop: '0', paddingBottom: '0'});
    doc.activeElement = canvas;
    doc.hasFocus = () => true;
    doc.pointerLockElement = null;
    doc.exitPointerLock = () => {
        doc.pointerLockElement = null;
        doc.dispatchEvent(new Event('pointerlockchange'));
    };
    attach(canvas, guest, guest.observer_open(), life.signal, true);
    const size = (scale, css = 1) => {
        transform = css;
        canvas.width = 200 * scale;
        canvas.height = 100 * scale;
    };
    size(1);
    const lock = (target = canvas) => {
        doc.pointerLockElement = target;
        doc.dispatchEvent(new Event('pointerlockchange'));
    };
    const makeEvent = ([movementX, movementY], isPrimary = true) => Object.assign(new Event('pointermove'), {
        movementX, movementY, isPrimary, pointerType: 'mouse', pointerId: 1,
        clientX: 8 + 50 * transform, clientY: 8 + 50 * transform,
    });
    const fields = ['x','y','dx','dy','locked_dx','locked_dy','focused','positioned']
        .filter(field => guest['observer_' + field]);
    const sample = () => {
        guest.observer_sample(canvas.width, canvas.height);
        return fields.map(field => guest['observer_' + field]());
    };
    return {guest, canvas, other, doc, lock, size, makeEvent, sample, life, fields,
        move: (delta, primary, target = canvas) => target.dispatchEvent(makeEvent(delta, primary))};
}

const batch = [[-3, 5], [-1.5, 2]];
const f = await setup('new', newer);
const observed = [];
const moveBatch = () => batch.forEach(delta => f.move(delta));
function expect(name, expected) {
    const actual = f.sample();
    assert.deepEqual(actual, expected, name);
    observed.push({name, fields: f.fields, actual});
}
moveBatch();
expect('unlocked', [50,50,-4.5,7,0,0,1,1]);
f.lock();
moveBatch();
expect('locked 1x', [50,50,-4.5,7,-4.5,7,1,1]);
expect('consume twice', [50,50,0,0,0,0,1,1]);
f.size(2);
moveBatch();
expect('locked 2x', [100,100,-9,14,-4.5,7,1,1]);
f.size(1, 2);
f.move(batch[0]);
f.size(2, 2);
f.move(batch[1]);
expect('transform and resize between events', [100,100,-3,4.5,-4.5,7,1,1]);
f.move(batch[0], false);
f.move(batch[1], true, f.other);
expect('nonprimary and unrelated event target', [100,100,0,0,0,0,1,1]);
moveBatch();
f.doc.exitPointerLock();
expect('release clears', [0,0,0,0,0,0,1,0]);
f.lock(f.other);
moveBatch();
expect('unrelated lock owner', [100,100,-4.5,7,0,0,1,1]);
f.lock();
moveBatch();
f.canvas.dispatchEvent(new Event('blur'));
expect('blur clears same owner', [0,0,0,0,0,0,0,0]);
f.canvas.dispatchEvent(new Event('focus'));
f.lock();
moveBatch();
expect('reacquire', [100,100,-4.5,7,-4.5,7,1,1]);
f.life.abort();

const compat = await setup('old', newer);
for (const captured of [false, true]) {
    if (captured) compat.lock();
    batch.forEach(delta => compat.move(delta));
    const actual = compat.sample();
    assert.deepEqual(actual, [50,50,-4.5,7,1,1]);
    observed.push({name: 'old guest, new binding, captured=' + captured, fields: compat.fields, actual});
}
compat.life.abort();

const timings = [];
const pair = [await setup('old', older), await setup('new', newer)];
for (const captured of [false, true]) {
    if (captured) pair.forEach(entry => entry.lock());
    const prepared = pair.map(entry => batch.map(delta => entry.makeEvent(delta)));
    for (let round = -1; round < 5; round++) {
        for (const index of round % 2 ? [1, 0] : [0, 1]) {
            const entry = pair[index];
            const events = prepared[index];
            const count = round < 0 ? 20000 : 100000;
            global.gc?.();
            const before = process.memoryUsage();
            const cpu = process.cpuUsage();
            const start = performance.now();
            for (let i = 0; i < count; i++) {
                for (const event of events) entry.canvas.dispatchEvent(event);
                entry.guest.observer_sample(200, 100);
            }
            const wallMs = performance.now() - start;
            const used = process.cpuUsage(cpu);
            const after = process.memoryUsage();
            assert.equal(entry.guest.observer_dx(), -4.5);
            assert.equal(entry.guest.observer_dy(), 7);
            if (index === 1) {
                assert.equal(entry.guest.observer_locked_dx(), captured ? -4.5 : 0);
                assert.equal(entry.guest.observer_locked_dy(), captured ? 7 : 0);
            }
            if (round >= 0) timings.push({
                captured, round, version: index ? 'new' : 'old', count, wallMs, cpuUs: used,
                rssBefore: before.rss, rssAfter: after.rss, heapBefore: before.heapUsed,
                heapAfter: after.heapUsed, wasmBytes: entry.guest.memory.buffer.byteLength,
            });
        }
    }
}
pair.forEach(entry => entry.life.abort());
console.log(JSON.stringify({node:process.version, observed, timings}, null, 2));
