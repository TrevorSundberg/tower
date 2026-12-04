import {attachCanvasInput} from './new.mjs';
import {attachCanvasInput as attachOld} from './old.mjs';

const canvas = document.querySelector('#target');
const other = document.querySelector('#other');
const trace = [];
const lock = () => document.pointerLockElement?.id ?? null;
const log = (type, fields = {}) => trace.push({type, lock: lock(), ...fields});
for (const type of ['pointerlockchange', 'pointerlockerror', 'pointermove', 'click', 'keydown', 'blur', 'focus']) {
    document.addEventListener(type, e => log(type, {
        target: e.target.id, trusted: e.isTrusted, primary: e.isPrimary, key: e.key,
        mx: e.movementX, my: e.movementY, cx: e.clientX, cy: e.clientY,
    }), true);
}
for (const element of [canvas, other]) {
    element.addEventListener('click', async e => {
        if (!e.isTrusted || lock()) return;
        try { await element.requestPointerLock(); log('request resolved'); }
        catch (error) { log('request rejected', {name: error.name, message: error.message}); }
    });
}
const load = async version => (await WebAssembly.instantiateStreaming(fetch(version + '.wasm'), {
    tower: {trap() { throw Error('guest trapped'); }},
})).instance.exports;
const guests = {new: await load('new'), old: await load('old')};
let guest, lifetime;
function use(version, oldBinding = false) {
    lifetime?.abort();
    lifetime = new AbortController();
    guest = guests[version];
    (oldBinding ? attachOld : attachCanvasInput)(canvas, guest, guest.observer_open(), lifetime.signal, true);
    canvas.focus();
}
function sample(label) {
    guest.observer_sample(canvas.width, canvas.height);
    const fields = Object.fromEntries(['x','y','dx','dy','focused','positioned','locked_dx','locked_dy']
        .filter(name => guest['observer_' + name]).map(name => [name, guest['observer_' + name]()]));
    if (label) log('sample', {label, ...fields});
    return fields;
}
function size(scale, transform = 1) {
    canvas.width = 200 * scale;
    canvas.height = 100 * scale;
    canvas.style.transformOrigin = 'top left';
    canvas.style.transform = 'scale(' + transform + ')';
}
function inject(dx, dy, primary = true, target = canvas) {
    const rect = target.getBoundingClientRect();
    const event = new PointerEvent('pointermove', {bubbles:true, pointerType:'mouse', pointerId:1,
        isPrimary:primary, clientX:rect.left + rect.width / 4, clientY:rect.top + rect.height / 2});
    Object.defineProperties(event, {movementX:{value:dx}, movementY:{value:dy}});
    target.dispatchEvent(event);
}
use('new');
Object.assign(window, {fixture:{canvas, other, trace, lock, log, use, sample, size, inject}});
