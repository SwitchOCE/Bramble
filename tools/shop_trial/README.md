# Bramble practice

On this Windows checkout, open [Play.cmd](Play.cmd). On a new checkout, set `GODOT` to the Godot 4.7.2 editor executable. The launcher uses Git for Windows for its timeout. This is a standalone practice scene. The standard game and its ghost store stay untouched.

The guide beside the board shows what to try and where to look. You can fold it away and open it again. It only appears in the starting shop of a prepared scenario. Choose **Full game** to play without it.

**The hand-me-down · Play turn 5.** Spend all 15 gold on a level. Can you win the fight with the four units you already have? Drag the Hedgerow Scout. The gold thread shows who would inherit its Attack if it died here now. Someone else might die first. In the fight, watch where the spark lands.

Press **Esc** to replay the opening or restart turn 5 against another opponent. Each start has its own shop. Either one can continue to a full game. **H** switches board hints and the transfer animation. **G** switches shop glass. Turn 5 starts with quieter glass. Other openings start with the original art. With quieter glass, the shop leaves third copies in full colour. Point to a card to light its matches.

**The third copy · Fixed rewards, Turn 4.** You have 11 gold. A level costs 9. Two cards can make triples, one costs 2 and the other 3. Would you sell anything to level first? Choose Quit to start to switch rules. Turn 2 starts with one pair. Full game starts from scratch.

At the results screen, choose **Review fights**. Previous and Next show the formations just before each fight you played. Choose **Retry turn** to reopen that shop and play on. The trial repeats your earlier moves with the same seed and opponents. A retry replaces the rest of that run. Esc returns from a fight review to the results. Closing the game discards the history.

The first game under each rule generates seven matching ghost runs, then reuses them in memory. The [openings](opening.gd) play legal actions from seeds 4, 322, 985 and 37337. In a full game you can pass `--seed 101` to compare the same start. Ordinary offers can diverge as early as turn three.

## Checks and reproduction

From an imported project, with Godot on PATH, use the following commands. For a new checkout run `timeout -k 10 300 godot --headless --import` first.

```sh
timeout -k 10 43200 godot res://tools/shop_trial/trial.tscn
timeout -k 10 120 godot --headless --fixed-fps 15 res://tools/shop_trial/trial.tscn -- --trial stamped --formation --autoplay
timeout -k 10 120 godot --headless --fixed-fps 15 res://tools/shop_trial/trial.tscn -- --trial stamped --rematch --autoplay
timeout -k 10 120 godot --headless --quit-after 1 -s res://tools/shop_trial/encounter_check.gd
timeout -k 10 120 godot --headless --quit-after 1 -s res://tools/shop_trial/guide_steps_check.gd
timeout -k 10 60 godot --headless --quit-after 1 -s res://tools/shop_trial/inheritance_check.gd
timeout -k 10 120 godot --headless --fixed-fps 60 --quit-after 1800 res://tools/shop_trial/flight_check.tscn
timeout -k 10 120 godot --headless --fixed-fps 15 res://tools/shop_trial/trial.tscn -- --trial stamped --two-pairs --autoplay
timeout -k 10 150 godot --headless --fixed-fps 15 --quit-after 800 res://tools/shop_trial/retry_check.tscn -- stamped
timeout -k 10 60 godot --headless --quit-after 1 -s res://tools/shop_trial/checks.gd
timeout -k 10 120 godot --headless --quit-after 1 -s res://tools/shop_trial/smoke.gd
timeout -k 10 120 godot --headless --quit-after 1 -s res://tools/shop_trial/fork.gd
for variant in control visitors stamped; do
  timeout -k 10 600 godot --headless --quit-after 1 -s res://tools/shop_trial/compare.gd -- "$variant" 101 108
done
```

Check logs for script errors and the expected pass or finish line as well as exit status. The scene accepts `--trial control`, `--trial visitors` or `--trial stamped` after `--`. Use `--formation` or `--rematch` with stamped for turn 5, `--two-pairs` for turn 4 or `--full-game` for turn 1. Without an opening flag it starts on turn 2. On Windows, `Play.cmd --check` runs the headless fixed-reward game from turn 5.

The [shop test plan](../../docs/design/shop-experiment.md) defines the rejection criteria. The comparison prints JSON lines with action summaries and scores in turn 4, 8, 11 order. Each buying line grows against a levels-first sparring partner. Health can fall below zero because these board comparisons continue after lethal. Full games use normal elimination. All field data is generated from the chosen rules and validated before use. Nothing is written to a player's match history.

<details>
<summary>Turn 5 solutions and limits of the evidence</summary>

Use the fixed rewards field at seed 700. Level first in both [encounters](encounter_check.gd). Changing the named move turns 6 damage taken into 6 dealt in each recorded fight. Other moves can win too.

- **985, seat 5.** Move the Scout one space right onto the Guard post. It fights at 14/16 but passes only its own 8 Attack. Across fight seeds 201–300 in the original seat order this formation won 98 fights. Moving the Piper to the middle of the back row as well won all 100. Either heir did well with the Scout on the post.
- **37337, seat 2.** The Scout already occupies the post. Move the Piper into the middle of the back row. It wins the distance tie with the Sister by reading order. The Sister would have attacked immediately into a 2-Health Hedge Knight with Fury. Letting the Piper inherit instead won 59, drew 38 and lost 3 across the same fight seeds. Leaving the board alone lost all 100.

These are deliberately selected positions. Varying combat randomness tests how much the result depends on a lucky hit. It can't tell us how often the decision comes up during ordinary play.

</details>
