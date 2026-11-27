# Tower editor support

This directory is a standalone, declarative VS Code language extension and the
source of the proposed GitHub TextMate grammar. All newly authored files in this
directory are covered by [LICENSE](LICENSE); that license does not apply to Tower
sources elsewhere in this repository.

| Identity | Value |
| --- | --- |
| Display name | Tower |
| Extension / language ID | `.tower` / `tower` |
| TextMate scope | `source.tower` |
| Grammar | `syntaxes/tower.tmLanguage.json` |

From the repository root, launch an isolated extension development window:

```sh
code --extensionDevelopmentPath="$(pwd)/editors/tower" .
```

PowerShell:

```powershell
code --extensionDevelopmentPath="$($PWD.Path)/editors/tower" .
```

Open a `.tower` file and select **Tower** if the language mode is not automatic.
No executable extension entry point or network service is needed. The required
`publisher` field uses `tower-local` solely as a local extension identifier. It
does not claim a registered Marketplace publisher; choose and verify an owned
publisher before any future Marketplace release.

## Highlighting contract

The grammar recognizes common Bedrock/Foundation/Tower declarations, strings,
comments, escaped identifiers, grammar captures, operators and decimal integers.
It treats `/.../` as a pattern only inside `token`/`skip` declarations, keeping
ordinary division separate; character classes can contain a slash. Built-in
type names receive a lexical color, not semantic name resolution. Both quote
styles are strings. Backticks quote identifiers.

Tower can redefine its grammar within a file, which a static TextMate grammar
cannot execute or track. Custom syntax, imported grammar changes, user-defined
types and compiler diagnostics remain the compiler/playground's responsibility.
This is editor metadata, not another Tower parser or semantic model. Retired
`const` shorthand is deliberately not advertised as a declaration keyword.

## Validation

```sh
npm ci --prefix editors/tower
npm test --prefix editors/tower
```

`npm test` and the editor CI workflow run the two annotated subjects with
`vscode-tmgrammar-test` and the pinned VS Code TextMate/Oniguruma engine.
The standalone extension needs only Node (CI uses 22), npm and the locked
dev dependencies. The subject files include a multiline grammar declaration,
a block comment and an unfinished string.

To exercise the Tower companions, use the full repository checkout with the
same npm dependencies and a portable test reactor supporting `compileTests`.
From the repository root, run:

```sh
TOWER_TEST_WASM=/absolute/path/to/tower.wasm npm run test:tower --prefix editors/tower
```

The default reactor path is `build/browser-wasi/tower.wasm`. The host tokenizes
the same full subject lines in order, carrying the TextMate rule stack across
lines. The two companions check the 22 grammar and 32 highlighting ranges.
Their comments identify the physical fixture lines. Assertion arguments use
one-based subject lines after removing the header and annotations, and zero-based
UTF-16 columns with an exclusive end. Tower checks each overlapping token's
ordered scopes and exclusions. When editing a range, update its standalone
annotation and companion assertion together.

The editor fixtures are excluded from the candidate Linguist classifier samples.
GitHub's PCRE-based grammar compiler must also be run during eventual submission;
passing these tests does not claim that upstream check has run.

See [GitHub preparation](../../docs/github_language_support.md) for remaining
adoption, sample-license and upstream integration requirements.
