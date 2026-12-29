# Card Saga

Six card games in one app: 7 de Trébol, Brisca, Carioca, Escoba, Tele and ONE. Play against bots, with
people nearby without internet, or online in private rooms.

In development. All six games are in, checked move by move against their web versions:
[7 de Trébol](https://github.com/tletelieru/7-de-trebol), [Brisca](https://github.com/tletelieru/brisca),
[Carioca](https://github.com/tletelieru/carioca), [Escoba](https://github.com/tletelieru/escoba),
[Tele](https://github.com/tletelieru/tele) and [ONE](https://github.com/tletelieru/uno).

## Run it

Requires Godot 4.8 and Node 24. Set `GODOT_BIN` to the Godot program if it isn't on your path.

```sh
node tools/godot.mjs import
node tools/web.mjs            # http://localhost:5195/card-saga/
```

| Command | What it does |
| --- | --- |
| `node tools/godot.mjs test` | Runs the tests |
| `gdformat --check app core net server tests` | Checks the format (gdtoolkit 4.8.0) |
| `gdlint app core net server tests` | Runs the linter |
| `godot --headless --path . -s res://tests/manual/simulate.gd -- --game=brisca --matches=400` | Plays bots against each other |
| `node tools/fixtures/brisca.mts ../brisca` | Rebuilds the reference matches from the web version |
| `node tools/fixtures/carioca.mts ../carioca` | The same for Carioca |
| `node tools/fixtures/escoba.mts ../escoba` | The same for Escoba |
| `node tools/fixtures/trebol.mts ../7-de-trebol` | The same for 7 de Trébol |
| `node tools/fixtures/tele.mts ../tele` | The same for Tele |
| `node tools/fixtures/one.mts ../uno` | The same for ONE |

## How it works

| Folder | What lives there |
| --- | --- |
| `core` | Rules and bots, with no nodes |
| `net` | Messages, transports and rooms |
| `server` | The online server |
| `app` | Screens, shared components and theme |

## License

Copyright (c) 2026 tletelieru. All rights reserved. See [LICENSE](LICENSE). The fonts in `assets/fonts`
and gdUnit4 in `addons` keep their own licenses.
