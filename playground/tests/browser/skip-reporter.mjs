// A case that is left out is left out by sets.json. A skipped or missing case is an error.
export default class {
  onBegin(config, suite) { this.cases = suite.allTests(); }
  onEnd() {
    const skipped = this.cases.filter(test => test.outcome() === 'skipped');
    for (const test of skipped) console.error('Unexpected skip: ' + test.titlePath().filter(Boolean).join(' › '));
    if (skipped.length) return {status:'failed'};
  }
  printsToStdio() { return false; }
}
