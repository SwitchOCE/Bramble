# The third copy

On this Windows checkout, open [Play.cmd](Play.cmd). On a new checkout, set `GODOT` to the Godot 4.7.2 editor executable. The launcher uses Git for Windows for its timeout. This is a standalone practice scene. The standard game and its ghost store stay untouched.

**Try Turn 4 with Fixed rewards.** You have 11 gold. A level costs 9. Two cards can make triples, one costs 2 and the other 3. Would you sell anything to level first? Press Esc to replay the opening or choose Quit to start to switch rules. Turn 2 starts with one pair. Full game starts from scratch.

Press **G** in the shop to switch the glass on the same board. The original art is the default. With quieter glass, the shop leaves third copies in full colour. Point to a card to light its matches. The choice lasts until you close the trial.

At the results screen, choose **Review fights**. Previous and Next show the formations just before each fight you played. Choose **Retry turn** to reopen that shop and play on. The trial repeats your earlier moves with the same seed and opponents. A retry replaces the rest of that run. Esc returns from a fight review to the results. Closing the game discards the history.

The first game under each rule generates seven matching ghost runs, then reuses them in memory. The two openings play legal actions from seeds 4 and 322. In a full game you can pass `--seed 101` to compare the same start. Ordinary offers can diverge as early as turn three.

## Checks and reproduction

From an imported project, with Godot on PATH, use the following commands. For a new checkout run `timeout -k 10 300 godot --headless --import` first.

```sh
timeout -k 10 43200 godot res://tools/shop_trial/trial.tscn
timeout -k 10 120 godot --headless --fixed-fps 15 res://tools/shop_trial/trial.tscn -- --trial stamped --two-pairs --autoplay
timeout -k 10 150 godot --headless --fixed-fps 15 --quit-after 800 res://tools/shop_trial/retry_check.tscn -- stamped
timeout -k 10 60 godot --headless --quit-after 1 -s res://tools/shop_trial/checks.gd
timeout -k 10 120 godot --headless --quit-after 1 -s res://tools/shop_trial/smoke.gd
timeout -k 10 120 godot --headless --quit-after 1 -s res://tools/shop_trial/fork.gd
for variant in control visitors stamped; do
  timeout -k 10 600 godot --headless --quit-after 1 -s res://tools/shop_trial/compare.gd -- "$variant" 101 108
done
```

Check logs for script errors as well as exit status. The scene accepts `--trial control`, `--trial visitors` or `--trial stamped` after `--`. Use `--two-pairs` for turn 4 or `--full-game` for turn 1. Without either flag it opens on turn 2. On Windows, `Play.cmd --check` runs the headless fixed-reward game from turn 4.

The [test plan](../../docs/design/shop-experiment.md) defines the rejection criteria. The comparison prints JSON lines with action summaries and scores in turn 4, 8, 11 order. Each buying line grows against a levels-first sparring partner. Health can fall below zero because these board comparisons continue after lethal. Full games use normal elimination. All field data is generated from the chosen rules and validated before use. Nothing is written to a player's match history.
