// The guest runs synchronously in an execution worker. Snapshot foreign input
// ranges here. The canvas owner resolves these handles into browser objects.
const decoder = new TextDecoder('utf-8', {fatal:true});
const streamBytes = 4 * Uint32Array.BYTES_PER_ELEMENT;

function bytes(context, pointer, size) {
  const memory = context.memory(), start = Number(pointer);
  if (!Number.isSafeInteger(start) || start <= 0 || !Number.isSafeInteger(size) ||
      size < 0 || size > memory.byteLength - start) throw Error('GPU input is outside guest memory');
  return memory.subarray(start, start + size);
}

function string(context, pointer) {
  const memory = context.memory(), start = Number(pointer);
  bytes(context, pointer, 1);
  const range = memory.subarray(start, start + 3073);
  const end = range.indexOf(0);
  if (end <= 0) throw Error('Expected a nonempty NUL-terminated GPU asset or entry point');
  return decoder.decode(range.subarray(0,end));
}

function integer(value) {
  const n = Number(value);
  if (!Number.isSafeInteger(n) || n < 0) throw Error('GPU argument exceeds browser integer precision');
  return n;
}

export function graphicsImports(submit) {
  let frame, next = 1;
  const handles = new Map();
  function handle(kind) {
    const id = next++;
    handles.set(id, kind);
    return id;
  }
  function check(id, kind) {
    if (handles.get(Number(id)) !== kind) throw Error('Invalid or expired GPU ' + kind);
    return Number(id);
  }
  function append(op, ...args) {
    if (!frame) throw Error('GPU frame is not open');
    frame.commands.push([op, ...args]);
  }
  function create(kind, op, ...args) {
    const id = handle(kind);
    append(op, id, ...args);
    return id;
  }
  function encoder(id) {
    check(id, 'frame');
    if (frame.pass) throw Error('GPU pass is still open');
  }
  function begin(id, kind, ...args) {
    encoder(id);
    frame.pass = create(kind, 'begin-' + kind, ...args);
    return frame.pass;
  }
  function end(id, kind) {
    append('end', check(id, kind));
    handles.delete(Number(id));
    frame.pass = 0;
  }
  function bind(pass, kind, pipeline, group, binding, buffer, offset, size) {
    append('bind', check(pass, kind), check(pipeline, kind + '-pipeline'), group, binding,
      check(buffer, 'buffer'), integer(offset), integer(size));
  }
  return {
    gpu_begin_frame(context, width, height, format) {
      if (frame) throw Error('GPU frame is already open');
      if (!width || !height) throw Error('Canvas extent must be positive');
      frame = {width, height, format, commands:[], pass:0};
      return handle('frame');
    },
    gpu_shader(ctx, id, asset) {
      check(id, 'frame');
      return create('shader','shader',string(ctx, asset));
    },
    gpu_buffer(ctx, id, usage, size, initial) {
      check(id, 'frame');
      size = integer(size);
      return create('buffer','buffer',usage,size,Number(initial) ? bytes(ctx, initial, size).slice() : null);
    },
    gpu_render_pipeline(ctx, id, vs, ve, fs, fe, topology, pointer, count) {
      check(id, 'frame');
      const streams = [];
      if (Number(count)) {
        const data = bytes(ctx, pointer, integer(count) * streamBytes);
        const view = new DataView(data.buffer, data.byteOffset, data.byteLength);
        for (let i = 0; i < data.byteLength; i += streamBytes) {
          streams.push({format:view.getUint32(i,true), location:view.getUint32(i+4,true),
            offset:view.getUint32(i+8,true), stride:view.getUint32(i+12,true)});
        }
      }
      return create('render-pipeline','render-pipeline',check(vs,'shader'),string(ctx, ve),
        check(fs,'shader'),string(ctx, fe),topology,streams);
    },
    gpu_compute_pipeline(ctx, id, shader, entry) {
      check(id, 'frame');
      return create('compute-pipeline','compute-pipeline',check(shader,'shader'),string(ctx,entry));
    },
    gpu_copy_buffer(ctx, id, src, srcOffset, dst, dstOffset, size) {
      encoder(id);
      append('copy',check(src,'buffer'),integer(srcOffset),check(dst,'buffer'),integer(dstOffset),integer(size));
    },
    gpu_begin_render: (ctx,id,clear) => begin(id,'render',clear),
    gpu_begin_compute: (ctx,id) => begin(id,'compute'),
    gpu_set_render_pipeline(ctx,pass,pipeline) { append('pipeline',check(pass,'render'),check(pipeline,'render-pipeline')); },
    gpu_set_compute_pipeline(ctx,pass,pipeline) { append('pipeline',check(pass,'compute'),check(pipeline,'compute-pipeline')); },
    gpu_set_vertex_buffer(ctx,pass,slot,buffer) { append('vertex',check(pass,'render'),slot,check(buffer,'buffer')); },
    gpu_bind_render_buffer(ctx,...args) { bind(args[0],'render',...args.slice(1)); },
    gpu_bind_compute_buffer(ctx,...args) { bind(args[0],'compute',...args.slice(1)); },
    gpu_draw(ctx,pass,count,instances,first,base) { append('draw',check(pass,'render'),count,instances,first,base); },
    gpu_draw_indirect(ctx,pass,buffer,offset) { append('indirect',check(pass,'render'),check(buffer,'buffer'),integer(offset)); },
    gpu_dispatch(ctx,pass,x,y,z) { append('dispatch',check(pass,'compute'),x,y,z); },
    gpu_end_render: (ctx,pass) => end(pass,'render'),
    gpu_end_compute: (ctx,pass) => end(pass,'compute'),
    gpu_compute_to_indirect(ctx,id,buffer) { encoder(id); check(buffer,'buffer'); },
    gpu_expect_bytes(ctx,id,buf,offset,pointer,size) {
      encoder(id);
      append('expect',check(buf,'buffer'),integer(offset),bytes(ctx,pointer,integer(size)).slice());
    },
    gpu_report_vertex_count(ctx,id,buf,offset) { encoder(id); append('count',check(buf,'buffer'),integer(offset)); },
    gpu_present(ctx,id) { encoder(id); submit(frame); frame = undefined; handles.clear(); },
  };
}
