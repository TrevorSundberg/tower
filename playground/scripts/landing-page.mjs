// Build boundary for the landing document. The demo's recorded first run goes
// into the page, so its code, controls and output show before the Tower
// engine starts. The page checks it against the live run.
const Placeholder = '<script type="application/json" id="first-run"></script>';

export function landingPage(html, catalog) {
  const [demo] = catalog.demos ?? [];
  if (!demo) throw new Error('landing-demos.json has no demo for the landing page.');
  if (typeof demo.stdout !== 'string' || typeof demo.stderr !== 'string')
    throw new Error('The landing demo has no recorded first run. Run prepare-landing-demos.mjs.');
  if (html.split(Placeholder).length !== 2) throw new Error('landing.html needs exactly one first-run placeholder.');
  const {entry, stdin, files, stdout, stderr} = demo;
  // Escape "<" so recorded text cannot close the script element.
  const json = JSON.stringify({entry, stdin, files, stdout, stderr}).replace(/</g, '\\u003c');
  return html.replace(Placeholder, () => Placeholder.replace('></', () => '>' + json + '</'));
}
