# Bramble

A woodland auto-battler in pre-production. Buy animals, arrange them in two staggered rows and face seven recorded opponents. The next playtest asks whether you can afford to improve your board every turn and still have a late game.

## Play Bramble

Open this project in Godot 4.7.2, run it with **F5** and choose **Play**. A new game prepares seven opponents locally. You can play from a clean checkout without downloading a field or setting launch options.

Drag a fighter from the shop onto the board. Drag a spell onto a highlighted target to cast it or into your hand to save it. The crossed swords start the fight. Your unspent gold carries over. At the end, choose **See boards** to revisit a turn or **Play again** for a new game. Retries last until you leave the match.

For a shorter game, choose **Practice → Play One Bad Apple** to take over on turn 7. The [play guide](tools/shop_trial/README.md) covers controls, prepared shops and earlier experiments.

## Development

- [Current direction and play order](docs/STATUS.md)
- [First shop experiment](docs/design/shop-experiment.md)
- [Run and check the project](docs/CLOUD_SETUP.md) · [Rules engine](src/core/README.md)
- [Repository handover](docs/orchestration/restart.md) · [Earlier work](docs/workstreams/README.md)
- [The Woodland Folio](docs/folio/woodland-folio.html) collects early art, species and world ideas. Serve `docs/folio/` over HTTP to view it.
