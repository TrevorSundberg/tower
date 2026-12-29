// The browser checks of a packaged site, on every platform:
//   node playground/scripts/check-browser.mjs [--set full|reduced|smoke] [Playwright arguments]
// tests/browser/sets.json says what a set leaves out and why.
import {spawnSync} from 'node:child_process';
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import {fileURLToPath} from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const args = process.argv.slice(2);
const name = args[0] === '--set' ? args.splice(0, 2)[1] : 'full';
const set = JSON.parse(readFileSync(root + 'tests/browser/sets.json', 'utf8'))[name];
if (!set) throw Error('Unknown browser set: ' + name);
process.env.TOWER_REQUIRE_BACKENDS ??= '1';

const cli = createRequire(root + 'package.json').resolve('@playwright/test/cli');
function playwright(list, options) {
  const {status, stdout, error} = spawnSync(process.execPath, [cli, 'test', ...list], {cwd:root, maxBuffer:1 << 28, ...options});
  if (error) throw error;
  if (status && stdout) process.stderr.write(stdout);
  return {status:status ?? 1, stdout};
}

// The list reporter's names are also what --test-list reads.
function choose() {
  const {status, stdout} = playwright(['--list', '--reporter=list', ...args], {encoding:'utf8', stdio:['ignore', 'pipe', 'inherit']});
  if (status) process.exit(status);
  const cases = stdout.split('\n').map(line => line.trim()).filter(line => line.startsWith('['));
  const matches = (line, {project, file, title}) => {
    const [, itsProject, itsFile, itsTitle] = /^\[(.*?)\] › (.*?):\d+:\d+ › (.*)$/.exec(line);
    return (!project || project === itsProject) && (!file || itsFile.endsWith(file)) && (!title || itsTitle.includes(title));
  };
  const kept = [], left = new Map();
  for (const rule of [...set.only ?? [], ...set.leaveOut ?? []])
    if (!args.length && !cases.some(line => matches(line, rule))) throw Error(name + ' names no case with ' + JSON.stringify(rule));
  for (const line of cases) {
    const reason = set.only ? !set.only.some(rule => matches(line, rule)) && set.reason
      : set.leaveOut.find(rule => matches(line, rule) && !rule.except?.some(part => line.includes(part)))?.reason;
    if (!reason) kept.push(line);
    else {
      const files = left.get(reason) ?? left.set(reason, {}).get(reason), file = line.split(':')[0];
      files[file] = (files[file] ?? 0) + 1;
    }
  }
  for (const [reason, files] of left)
    console.log(`Left out (${reason}):\n  ${Object.entries(files).map(([file, count]) => file + ' × ' + count).join('\n  ')}`);
  console.log(`Browser set ${name.toUpperCase()} (${set.about}): ${kept.length} of ${cases.length} cases, ${cases.length - kept.length} left out`);
  mkdirSync(root + '../build', {recursive:true});
  const file = root + '../build/browser-set.txt';
  writeFileSync(file, kept.join('\n') + '\n');
  return ['--test-list', file];
}

const chosen = name === 'full' ? [] : choose();
const reporter = args.findIndex(arg => arg.startsWith('--reporter='));
const reports = reporter < 0 ? '--reporter=list' : args.splice(reporter, 1)[0];
const {status} = playwright(['--shuffle=2412889', `${reports},./tests/browser/skip-reporter.mjs`, ...chosen, ...args], {stdio:'inherit'});
console.log(`Browser set ${name.toUpperCase()} ${status ? 'FAILED' : name === 'full' && !args.length ? 'passed: complete' : 'passed: NOT the complete set'}`);
process.exitCode = status;
