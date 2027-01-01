// A case that is left out is left out by sets.json. A skipped or missing case is an error.
// At the end it lists the processor time that each test needed in the browser.
const nameOf = test => test.titlePath().filter(Boolean).join(' › ');
export default class {
  onBegin(config, suite) { this.cases = suite.allTests(); }
  onEnd() {
    const costs = this.cases.map(test => [Number(test.annotations.findLast(({type}) => type === 'processor time')?.description), nameOf(test)])
      .filter(([seconds]) => seconds >= 0).sort(([a], [b]) => b - a);
    console.log(`Processor time of the browser: ${costs.reduce((sum, [seconds]) => sum + seconds, 0).toFixed(1)} s`);
    for (const [seconds, name] of costs) console.log(`${seconds.toFixed(1).padStart(7)} s  ${name}`);
    const skipped = this.cases.filter(test => test.outcome() === 'skipped');
    for (const test of skipped) console.error('Unexpected skip: ' + nameOf(test));
    if (skipped.length) return {status:'failed'};
  }
  printsToStdio() { return false; }
}
