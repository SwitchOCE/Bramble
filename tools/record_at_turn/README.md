# Open a recorded game at turn N on the buy screen

`tools/record_at_turn/open` opens a game record at the start of turn N on the real buy screen,
in a `tools/look` session, so a late-game board can be shot, clicked and filmed without playing
up to it. It answers "the late game" in [AGENT-BLIND-SPOTS.md](../../docs/AGENT-BLIND-SPOTS.md)
(item 5) for the buy screen only: not the fight screen, and not phone shapes.

```bash
scripts/records.sh games=10 first_seed=5001 directory=/data/weekend/b5/records  # ten bot games, under a minute
tools/record_at_turn/open /path/game.jsonl turn=12          # prints the look session's ID
tools/look/look shot --wait 5 turn-12                       # the PNG's path
tools/look/look stop
```

- **In:** a record (`.jsonl`, absolute or relative path), `turn=N`, and optionally `seat=0`,
  `ghost_store=/folder` for an async record (the folder its ghost runs are in, as in
  `scripts/records.sh`), and any `tools/look/look start` option such as `--timeout 150`.
- **Out:** a look session showing the buy screen as turn N opens for seat 0: that turn's new shop
  and gold, the board and hand as the last turn left them, and the turn's start effects playing.
  Shoot after `--wait 5` or so to let them finish; a heavy screen draws about 4 frames a second
  here.
- **The turns it can show:** those the seat was still in. The ready line in `tools/look/look log`
  lists them: `record_at_turn: ready seat 0 turn 12 (turns [1, ..., 12]) of ...`. A turn outside
  them, or a record that does not open, makes `open` fail with the reason.
- **Which records:** only those made by a build with the same rules hash as this checkout
  (replay refuses others), and only by the game's content (`GameContent`: the game, its tests and
  `scripts/records.sh`; not the league's core runner). Ten records from `scripts/records.sh` ran
  15 to 18 turns, and seat 0 (a FlowBot there) was still in at turn 12 in seven of them.

## Film it

`tools/feel/film` passes the environment on to the game, so name the record there and the scene
in the scenario:

```bash
BRAMBLE_RECORD=/path/game.jsonl BRAMBLE_RECORD_TURN=12 \
  tools/feel/film tools/record_at_turn/hover_demo.json /data/somewhere/turn-12.mp4
```

The scenario's `"scene"` is `res://tools/record_at_turn/record_at_turn.tscn`; its steps are
pointer moves in the screen's own pixels (`tools/feel/README.md`). The scene has no
`feel_point` names. The film starts as the scene opens, so it shows the turn's start effects.

## How it works

`record_at_turn.tscn` is the game's main scene (`src/main/main.gd`) with only its start
replaced. It reads the record, seat and turn from `BRAMBLE_RECORD`, `BRAMBLE_RECORD_SEAT` and
`BRAMBLE_RECORD_TURN` (and `BRAMBLE_GHOST_STORE`), which `open` sets. It replays the record to
the end of turn N - 1 with the game's own `RecordReplay`, which checks every hash on the way,
then hands that game to a `GameController`, as Main does after matching ghosts. The controller
starts turn N through the game's flow, so the shop is rolled by the game itself. The tool then
checks the state against the record's hash at turn N's start and fails on any difference.
Everything on screen is the game's own: the buy screen, Main's cog and pause panel, the card
browser and the Past boards button.

`tests/screens/test_record_at_turn.gd` plays a bot game, opens it at seat 0's last turn (turn
10 or later) and checks that the buy screen holds the record's state there: each board unit's
card, Attack, Health, gilt and keyword pills as drawn, the hand, the shop's units and spells,
gold and tier. It also checks that turn N - 3's screen does not match turn N's record.

## What it cannot do

- **Seat 0 only.** The game's screens draw `GameFlow.HUMAN`, which is seat 0. Other seats would
  need that made a field of `GameFlow` and used by `ViewAdapter` and `GameController`: a change to
  the game's code, not made here. In a bot record seat 0 is a FlowBot; in a played record it is
  the player.
- **The start of a turn only.** The board after the turn's buys is the board at the start of
  turn N + 1, except on the seat's last turn.
- **After End turn it is no longer the record.** The game plays on from the record's state, but
  no seat but the screen's acts, so the fight and the turns after are not the recorded ones.
  Past boards is empty: replay keeps no fight logs.
- **What the screen looks like is not checked.** The test reads the screen's cards and
  counters, not pixels. Whether a full late board is laid out well, readable or pleasant is for
  a person to judge. Everything in `tools/look/README.md` and `tools/feel/README.md` about what
  those tools cannot see holds here too.
- Going back to the start screen (pause panel, Quit to start) or Play again closes the tool.
