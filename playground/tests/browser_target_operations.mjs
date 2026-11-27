import {detectBrowserTarget, inferBrowserTarget} from '../src/browser-target.mjs';
import {linkInputsForTarget, savedTargetSelection, targetChoices, targetInputs, targets, targetSelectionKey} from '../src/targets.mjs';
import {guestString} from './guest_text.mjs';

const json = (context, pointer) => JSON.parse(guestString(context, pointer));

export const targetOperations = {
  async detect_target(context, platform, request, hints, timeout) {
    const values = hints ? json(context, hints) : undefined;
    const requests = {
      absent:undefined,
      rejected:() => Promise.reject(Error('denied')),
      stalled:() => new Promise(() => {}),
      resolved:async () => values,
    };
    const mode = guestString(context, request);
    if (!Object.hasOwn(requests, mode)) throw new Error('Unknown hint request ' + mode);
    const nav = {platform:guestString(context, platform), userAgentData:{getHighEntropyValues:requests[mode]}};
    return [await detectBrowserTarget(nav, timeout || undefined)];
  },
  infer_marker(context, nav, hints) {
    return [inferBrowserTarget(json(context, nav), hints ? json(context, hints) : undefined)];
  },
  read_selection(context, key, value, deny) {
    const storedKey = key ? guestString(context, key) : targetSelectionKey;
    const storedValue = guestString(context, value);
    const selection = savedTargetSelection({getItem(name) {
      if (deny) throw Error('denied');
      return name === storedKey ? storedValue : null;
    }});
    return [{...selection, selection:JSON.stringify(selection), choices:JSON.stringify(Object.keys(targetChoices)),
      keys:JSON.stringify(Object.keys(selection ?? {})),
      enabled:JSON.stringify(Object.entries(selection ?? {}).filter(([,enabled]) => enabled))}];
  },
  async profile_inputs(context, key) {
    const requested = [];
    let inputs, diagnostic = '';
    try {
      inputs = await targetInputs(targets[guestString(context, key)] ?? {}, async path => {
        requested.push(path);
        return Uint8Array.of(1);
      });
    } catch (error) { diagnostic = error.message; }
    return [{requested:JSON.stringify(requested), keys:JSON.stringify(Object.keys(inputs ?? {})),
      inputs:JSON.stringify(inputs), diagnostic}];
  },
  linked_inputs(context, inputs, key) {
    const linked = linkInputsForTarget(json(context, inputs), guestString(context, key));
    return [{linked:JSON.stringify(Object.keys(linked))}];
  },
};
