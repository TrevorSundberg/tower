# Reload a Tower module in a running Linux program

`import dynamic` compiles a module into the program like any import, installs
its sources beside the executable and reloads them while the program runs.
[`host.tower`](host.tower) scores each line of standard input with
[`scripts/score.tower`](scripts/score.tower), which imports its sibling
[`scripts/offset.tower`](scripts/offset.tower).

```tower
import tower;
import library.platform;
import dynamic scripts.score;

var line: u8[256];
var length: usize = 0;
var byte: u8 = 0;
while platform_read(0, &byte, 1) == 1 {
    if byte != *"\n" {
        if length < 255 { line[length] = byte; length++; }
        continue;
    }
    line[length] = 0;
    if length != 0 { print(score.script_entry(&line[0]) * 2); }
    length = 0;
}
```

The score of a line is twice the sum of its first byte's low five bits and five. Input
`P0` prints `42` and `Q0` prints `44`.

## Build and edit

Use the native Linux x64 development compiler for this example.

```sh
mkdir -p build/script_import
towerc scaffolding/examples/script_import/host.tower -o build/script_import/host
build/script_import/host
```

Type `P0` and press Enter. The program prints `42`. Now change `+ 5` to `+ 8`
in the installed `build/script_import/scripts/offset.tower` and save. Standard
error reports the reload, and the next `P0` prints `48`. Editing an imported
module recompiles every dynamic module that reads it. A compile error keeps the
running code and reports the file, line and column. A change to the signature
of `script_entry` keeps the running code and reports "Restart needed".

[`static_host.tower`](static_host.tower) imports the same modules as an ordinary
import and prints `42` once. An ordinary import keeps the version it compiled.

[`browser_host.tower`](browser_host.tower) is the same host for one byte of
input, as the Playground's editable project used it.

See [`../dynamic_reload`](../dynamic_reload/README.md) for the reload tiers and
the settings that control them.
