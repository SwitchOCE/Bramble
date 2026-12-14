# Bramble

A woodland auto-battler in pre-production. Buy animals, arrange them in two staggered rows and face seven recorded opponents. The next playtest asks whether you can afford to improve your board every turn and still have a late game.

## Play the current experiment

With Godot 4.7.2 and Git for Windows, set `GODOT` to the editor executable. Run `tools\shop_trial\Play.cmd --understudy --procession --trail` and choose **Play**. For a guided turn choose **Practice → Play One Bad Apple**. [Practice instructions](tools/shop_trial/README.md) cover the controls and other shops.

This runs Trade Routes on the practice scene. Running the default Godot scene still opens the standard game. Practice generates its own opponents and leaves saved games alone.

## Development

- [Current direction and play order](docs/STATUS.md)
- [First shop experiment](docs/design/shop-experiment.md)
- [Run and check the project](docs/CLOUD_SETUP.md) · [Rules engine](src/core/README.md)
- [Repository handover](docs/orchestration/restart.md) · [Earlier work](docs/workstreams/README.md)
- [The Woodland Folio](docs/folio/woodland-folio.html) collects early art, species and world ideas. Serve `docs/folio/` over HTTP to view it.
