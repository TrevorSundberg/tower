export function attachCanvasInput(canvas, guest, owner, signal, lockOnSecondary = false) {
signal.throwIfAborted();
const doc = canvas.ownerDocument, win = doc.defaultView;
const oldTab = canvas.getAttribute('tabindex');
const oldOutline = canvas.style.outline;
canvas.tabIndex = 0;
let locked = false;
const unlock = () => { if (doc.pointerLockElement === canvas) doc.exitPointerLock(); };
const focus = active => {
if (!active) unlock();
canvas.style.outline = active ? '2px solid Highlight' : oldOutline;
guest.canvas_input_focus(owner, active, win.performance.now());
};
canvas.addEventListener('focus', () => focus(true), {signal});
canvas.addEventListener('blur', () => focus(false), {signal});
win.addEventListener('focus', () => focus(doc.activeElement === canvas), {signal});
win.addEventListener('blur', () => focus(false), {signal});
canvas.addEventListener('pointerdown', () => canvas.focus({preventScroll:true}), {signal});
if (lockOnSecondary) {
canvas.addEventListener('contextmenu', e => { if (doc.activeElement === canvas) {e.preventDefault(); canvas.requestPointerLock()?.catch(console.error)} }, {signal});
doc.addEventListener('pointerlockchange', () => { const next = doc.pointerLockElement === canvas; if (locked && !next) guest.canvas_input_cancel(owner,win.performance.now()); locked = next; }, {signal});
}
const keys = new Map([['KeyW',1
],['KeyS',2
],['ArrowUp',4
],['ArrowDown',8
],['ArrowLeft',16
],['ArrowRight',32
],]);
const key = (down,e) => {const button = keys.get(e.code);
if (button && guest.canvas_input_key(owner,button,down,e.repeat,e.altKey || e.ctrlKey || e.metaKey || e.isComposing,e.timeStamp)) e.preventDefault();
};
canvas.addEventListener('keydown', key.bind(null,true), {signal});
canvas.addEventListener('keyup', key.bind(null,false), {signal});
const pointerKinds = new Map([['mouse',1
],['pen',2
],['touch',3
]]);
const motion = e => { if (!e.isPrimary || doc.activeElement !== canvas) return;
if (doc.pointerLockElement === canvas) guest.canvas_input_locked_motion?.(owner,e.movementX,e.movementY,e.timeStamp);
const rect = canvas.getBoundingClientRect();
const css = win.getComputedStyle(canvas);
const sx = rect.width / canvas.offsetWidth, sy = rect.height / canvas.offsetHeight;
const left = parseFloat(css.paddingLeft), top = parseFloat(css.paddingTop);
guest.canvas_input_motion(owner,pointerKinds.get(e.pointerType) ?? 0,e.pointerId,e.timeStamp,(e.clientX-rect.left)/sx-canvas.clientLeft-left,(e.clientY-rect.top)/sy-canvas.clientTop-top,e.movementX/sx,e.movementY/sy,canvas.clientWidth-left-parseFloat(css.paddingRight),canvas.clientHeight-top-parseFloat(css.paddingBottom),canvas.width,canvas.height);
};
canvas.addEventListener('pointermove', motion, {signal});
canvas.addEventListener('pointercancel', e => {if (e.isPrimary) {unlock(); guest.canvas_input_cancel(owner,e.timeStamp)}}, {signal});
signal.addEventListener('abort', () => {
unlock();
guest.canvas_input_focus(owner,false,win.performance.now());
canvas.style.outline = oldOutline;
if (oldTab === null) canvas.removeAttribute('tabindex'); else canvas.setAttribute('tabindex',oldTab);
}, {once:true});
focus(doc.activeElement === canvas && doc.hasFocus());
}
