// One bridge per guest. The parse snapshot remains valid across a separate
// execution handle until the guest opens its next parse session.
export function createScannerBridge(subject, runToEnd) {
  const decoder = new TextDecoder('utf-8', {fatal: true});
  const encoder = new TextEncoder();
  let formatted;
  let labels = [];

  function readText(context, pointer) {
    const memory = context.memory();
    const end = memory.indexOf(0, pointer);
    if (!pointer || end < 0) throw new Error('Invalid guest text');
    return decoder.decode(memory.subarray(pointer, end));
  }

  function sendText(context, text) {
    if (typeof text !== 'string') throw new Error('Missing compiler result text');
    const bytes = encoder.encode(text + '\0');
    const pointer = context.allocate(bytes.length);
    if (!pointer) throw new Error('Cannot allocate guest result');
    context.memory().set(bytes, pointer);
    return pointer;
  }

  const imports = {
    scanner_parse(context, pointer, bedrock) {
      const source = readText(context, pointer);
      const handle = bedrock ? subject.createBedrock(source) : subject.create(source);
      try {
        const {end, events} = runToEnd(subject, handle);
        formatted = subject.format(handle);
        subject.inspect(handle);
        labels = events.flatMap(event => event.nodes.map(node => node.label));
        return sendText(context, end.status);
      } finally {
        subject.destroy(handle);
      }
    },
    scanner_format(context) {
      if (!formatted) throw new Error('No scanner format result');
      if (formatted.error) throw new Error(formatted.error);
      return sendText(context, formatted.source);
    },
    scanner_node_count: () => labels.length,
    scanner_node_label: (context, index) => sendText(context, labels[index]),
    scanner_execute(context, pointer) {
      const handle = subject.compile(readText(context, pointer));
      try {
        const result = subject.execute(handle);
        if (result.status !== 'done') throw new Error(result.error || result.status);
        return sendText(context, result.output);
      } finally {
        subject.destroyExecution(handle);
      }
    },
  };
  return {
    imports,
    close() {
      formatted = undefined;
      labels = [];
    },
  };
}
