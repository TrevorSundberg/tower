import {DiagnosticDelay} from '../src/diagnostic-delay.mjs';
import {registerEditorCases} from './editor_suite.mjs';
import {copyText, guestString} from './guest_text.mjs';

let delay, clock, published, fired;
await registerEditorCases('diagnostic_delay', ['departure.expected'], {
  edit: (_, revision) => delay.edit(revision),
  update: (context, channel, text, revision) => delay.update(guestString(context, channel),
    text ? guestString(context, text) : null, revision),
  reveal: () => delay.reveal(),
  reset: (_, revision) => delay.reset(revision),
  advance: (_, ms) => clock.tick(ms),
  timers_fired: () => fired,
  publications: context => copyText(context, JSON.stringify(published)),
}, t => {
  clock = t.mock.timers;
  clock.enable({apis:['setTimeout']});
  published = [];
  fired = 0;
  delay = new DiagnosticDelay((...event) => published.push(event), {
    setTimer: (fn, ms) => setTimeout(() => { fired++; fn(); }, ms),
  });
});
