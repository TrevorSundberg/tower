// Output DOM is virtualized. Assert/copy the CodeMirror document, not just the
// rendered viewport. Keep this test-only CodeMirror DOM bridge in one place.
export async function outputText(page, id, check = 'text') {
  return page.locator('#'+id).evaluate(async (element, check) => {
    const text = element.querySelector('.cm-content')?.cmView?.rootView?.view.state.doc.toString() ?? '';
    if (check === 'text') return text;
    if (!/\S/.test(text)) return false;
    if (check === 'nonblank') return true;
    if (check !== 'digest') throw Error('Unknown document check');
    const hash = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
    return new Uint8Array(hash).toHex();
  }, check);
}
