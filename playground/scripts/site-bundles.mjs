import {build} from 'esbuild';
import {createHash} from 'node:crypto';
import {mkdir, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';

// The pages' scripts and workers, each bundled into one file.
//     node scripts/site-bundles.mjs FOLDER
const root = fileURLToPath(new URL('..', import.meta.url));

export async function bundleSite(folder) {
  // Stamp the bundled object worker (including its WASI host, target and flags).
  // Nested workers report the same stamp before their objects can be retained.
  const objectHostMarker = 'TOWER_OBJECT_HOST_SHA256'.padEnd(64, '_');
  // The source maps name the sources as seen from here, wherever the folder is.
  const outdir = path.join(root, 'dist');
  // Without tsconfigRaw, esbuild takes a tsconfig.json from any folder above, such as your home folder.
  const {outputFiles} = await build({ define: {TOWER_OBJECT_HOST:JSON.stringify(objectHostMarker)}, absWorkingDir: root,
    entryPoints: ['src/app.mjs', 'src/worker.mjs', 'src/execution-worker.mjs', 'src/target-worker.mjs',
      'src/language-worker.mjs', 'src/compiler-build-worker.mjs', 'src/compiler-thread-worker.mjs',
      'src/compiler-isolation-worker.mjs', 'src/temporal-project-worker.mjs', 'src/graphics-worker.mjs', 'src/frame-worker.mjs',
      'src/landing.mjs', 'src/landing-worker.mjs', 'src/landing-compiler-worker.mjs', 'src/landing-llvm-worker.mjs'],
    outdir, write: false, bundle: true, tsconfigRaw: {}, format: 'esm', target: 'es2022', minify: true,
    sourcemap: true, outExtension: { '.js': '.js' }, legalComments: 'linked' });
  await mkdir(folder, {recursive:true});
  let stamped = false;
  for (const file of outputFiles) {
    const name = path.relative(outdir, file.path);
    let bytes = file.contents;
    if (name === 'compiler-build-worker.js') {
      if (!file.text.includes(objectHostMarker)) throw new Error('Missing compiler object host stamp');
      bytes = file.text.replaceAll(objectHostMarker, createHash('sha256').update(file.text).digest('hex'));
      stamped = true;
    }
    await writeFile(path.join(folder, name), bytes);
  }
  if (!stamped) throw new Error('Missing compiler object host');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  if (process.argv.length !== 3) throw new Error('Usage: node scripts/site-bundles.mjs FOLDER');
  await bundleSite(path.resolve(process.argv[2]));
}
