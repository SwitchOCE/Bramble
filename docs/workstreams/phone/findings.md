# Bramble on a phone: what an emulator run found

5 Dec 2026, weekend run, worker B1. The Android build of `dev` (3b06309e) was run for the first
time: on an emulated phone, one whole game played by taps and swipes at each of four screen
shapes, by [`tools/phone`](../../../tools/phone/README.md). This page lists what a phone player
would meet. Nothing here is ranked by taste, proposed or fixed.

**The pictures are not in Git.** The screenshot links below work only in a checkout that has
`docs/workstreams/phone/shots/`. On the Optiplex the 19 files are in
`/data/weekend/b1/findings/shots/` (6.5 MB).

**The tool is smaller now than the one that found these.** The gesture rows (1, 2 and 8 to 15)
and the tablet row came from the tool as it was at commit 7ceaf732. Today's tool plays the game
at the three phone shapes and nothing else; its README says how to try each gesture by hand.

## What this could not see

- **Touch feel.** A script sent every tap and swipe to the exact middle of its target. Whether
  a finger can hit these targets, and how a drag feels under a thumb that hides the card, was
  not seen. The sizes below are the only evidence on that.
- **A real GPU and real speed.** The emulator draws with software, one to two seconds a frame.
  Frame rate, loading time, heat and battery mean nothing here. Whether the glass shaders run
  on a real phone's GPU is not known.
- **Sound.** The emulator ran with sound off.
- **Real phones.** One Android version (14), no maker's skin, no notch or punch-hole camera, no
  gesture bar, no fold. Nothing ran on a physical device.
- **iPhone.** An iOS build needs a Mac with Xcode; nothing here runs one.
- **Most of the game.** One short game a shape (7 turns), played by a script that buys units and
  ends turns. Late boards, selling, Discover, the Compost and aura panels and the past-boards
  screen were not reached. A double tap and two fingers at once were not tried.

## The shapes

A dp is 1/160 inch, the unit Android sizes touch targets in; an sp is a dp at the default font
size. The game draws a fixed 1920 x 1080 picture and scales it to fit.

| Shape | Screen | The game's picture | Bars |
|---|---|---|---|
| `phone-20x9` (most phones since 2020) | 2400 x 1080 px, 914 x 411 dp | 1920 x 1080, scale 1.0 | 240 px (91 dp) left and right: 20% of the screen unused |
| `phone-16x9` | 1920 x 1080 px, 731 x 411 dp | fills it, scale 1.0 | none |
| `phone-small` | 1280 x 720 px, 640 x 360 dp | fills it, scale 0.67 | none |
| `tablet-16x10` | 2560 x 1600 px, 1280 x 800 dp | 2560 x 1440, scale 1.33 | 80 px (40 dp) top and bottom: 10% of the screen unused |

The tablet was run once and is no longer a shape of the tool.

## Findings

Limits used: a touch target under **48 dp** (Android's guideline); text under **12 sp** (the
smallest body text in Android's Material type scale). Sizes are for the two 411 dp phones
unless a shape is named; on `phone-small` everything is one eighth smaller again.
The gestures (rows 1, 2 and 8 to 15) were tried on `phone-20x9`. Rows 1, 2, 8 to 10 and 12 to 14 gave
the same answers on `phone-small` in earlier runs of the day; none of them depends on the shape.

| # | Screen | Shape | What a player meets | Evidence |
|---|---|---|---|---|
| 1 | Buy screen, turn 2 | `phone-20x9` | Android's Back closes the game at once, with no question. Opened again, it is at the start screen: the game in play is gone. | Log: `phone-probe: back request`, then the process is gone; [`20x9-after-back.jpg`](shots/20x9-after-back.jpg) shows Android's home screen; after reopening the screen is `start` |
| 2 | Buy screen, target choice | `phone-20x9` | A spell let go on the bare table asks "Choose a target". One tap on the bare table did not give the choice up; tapping a target ended it. No other touch was tried. On a PC, right click or Escape gives it up (`recruit_screen.gd`). | `target_choice_given_up_by_a_tap_elsewhere: false`; [`20x9-choose-a-target.jpg`](shots/20x9-choose-a-target.jpg) |
| 3 | Start, pause, result | phones | Every button is 22 dp tall (19 dp on `phone-small`): Play, Cards, Quit, Resume, Quit to start, Play again, Start screen, the two "Cards drop by" choices, Mute, the volume slider. | 300 x 58 px = 114 x 22 dp; [`20x9-start.jpg`](shots/20x9-start.jpg), [`20x9-pause.jpg`](shots/20x9-pause.jpg), [`20x9-result.jpg`](shots/20x9-result.jpg), [`small-start.jpg`](shots/small-start.jpg) |
| 4 | Buy and fight screens | phones | The settings cog is 22 to 24 dp across, the card browser and past-boards roundels 24 dp, Skip 57 x 26 dp, freeze 34 dp, tier and refresh 37 dp, leaderboard portraits 37 dp, shop spells 44 dp. At 48 dp or over: cards and slots (53 x 95 dp), End turn (55 dp), your portrait. On `phone-small` cards are 47 dp wide and End turn is 48 dp. | [`20x9-buy-screen.jpg`](shots/20x9-buy-screen.jpg), [`20x9-fight.jpg`](shots/20x9-fight.jpg), [`small-buy-screen.jpg`](shots/small-buy-screen.jpg); sizes in the run's `report.md` |
| 5 | Card browser | phones | Its filter buttons are 17.5 dp tall (the six tier buttons 22 x 17.5 dp) and the search box 20 dp tall. | [`20x9-cards.jpg`](shots/20x9-cards.jpg) |
| 6 | All | phones | Of the 299 pieces of text the probe listed inside the picture on eight screens of `phone-20x9` (start, card browser, buy, fight, fight result, play-out, pause, result), 288 have a font size under 12 sp. That count takes in text that was not on view: 13 card-browser entries scrolled below its list, and 73 behind the card browser or the pause panel. Coin prices and keyword symbols are not in it. Button words 9 sp; attack and health on cards 7.6 sp; a card detail's name 10 sp, its rules text 7 to 8 sp, its kind line 5.7 sp; leaderboard Health 8 sp; "Turn 1" 11 sp; Renown tags 5.3 sp; card names in the browser 5.7 sp. At 12 sp or over: the title, gold, your Health, "Paused", the result's heading, fight words such as "Draw", damage numbers, and the numbers on an enlarged card. | 15 different sizes under 12 sp, from 5.3 to 11.4 sp, in `final-2/phone-20x9/probe/*.json` |
| 7 | Cards, everywhere | phones | Keyword symbols on cards are 8.6 dp across (7.5 dp on `phone-small`). | Probe: smallest keyword symbol, `fight` |
| 8 | Buy screen | `phone-20x9` | A short tap on a card shows its detail (the PC's hover detail): the card enlarged, with its keywords explained down the left edge, over the leaderboard and the next shop cards. It stays until another tap elsewhere. | `tap_shows_card_detail: true`, `tap_elsewhere_hides_card_detail: true`; [`20x9-card-detail-after-tap.jpg`](shots/20x9-card-detail-after-tap.jpg) |
| 9 | Buy screen | `phone-20x9` | Pressing and holding a card picks it up and shows no detail, for as long as it is held (5 s tried). The detail comes once the finger lifts. | `card_detail_while_held: false`, `long_press_picks_card_up: true`; [`20x9-card-held-5s.jpg`](shots/20x9-card-held-5s.jpg) |
| 10 | Fight screen | `phone-20x9` | A short tap on a card in a fight shows nothing. On a PC its detail shows on hover. | `tap_in_fight: card_detail_shown false, card still in its place`; [`20x9-fight-after-tap-on-card.jpg`](shots/20x9-fight-after-tap-on-card.jpg) |
| 11 | Buy screen | `phone-20x9` | A shop card held up reaches 8 px past the top edge of the picture. | Probe: `shop Husk Sentry` at y = -8; [`20x9-card-held-5s.jpg`](shots/20x9-card-held-5s.jpg) |
| 12 | Card browser | `phone-20x9` | A tap on the search box puts the cursor in it, and on this emulator no on-screen keyboard appeared in 5 s. Letters sent as key presses do search ("sentry": 108 units to 2). The emulated phone is set up with `hw.keyboard=no`, and no other app's text box was tried on it, so this is something to check on a real phone, not a shown fault of Bramble. | Android: `mInputShown=false`; [`20x9-search-box-tapped.jpg`](shots/20x9-search-box-tapped.jpg) |
| 13 | Any | `phone-20x9` | The game is landscape only. Turned upright it stays sideways; turned to the other landscape it does not turn over. | Four quarter turns: the phone's gravity reading changes each time, the display stays `ROTATION_90`; [`20x9-phone-turned-to-other-landscape.jpg`](shots/20x9-phone-turned-to-other-landscape.jpg) |
| 14 | Buy screen | `phone-20x9` | Home, 8 s away, then the app started again directly (`am start`, not a tap on its icon or the recents list): the same game, same turn and gold, the same process. | `home_and_return: game_kept true, same_process true` |
| 15 | Card browser | `phone-20x9` | Android's font size setting was made larger while the game was open, written from outside (`settings put system font_scale 1.3`); Settings was not opened as a player would. 15 s later the phone was at its home screen and the game was not running. Whether the game crashed or Android restarted its activity is not known: the build's manifest does not list `fontScale` among the configuration changes the game handles itself. Whether the game's text would follow the setting was not seen. | `android_font_size: process gone, app_in_front false`; [`20x9-after-font-size-change.jpg`](shots/20x9-after-font-size-change.jpg) |
| 16 | Start screen, first launch | all | Android's own "Viewing full screen" notice covers the middle of the start screen until "Got it" is tapped. The tool marks it as read before starting. | [`20x9-first-launch-android-notice.jpg`](shots/20x9-first-launch-android-notice.jpg) (taken by hand before the tool did that) |
| 17 | Fight screen | all | From the code, not run: a fight's result stays 2.5 s and only the Space key moves on sooner (`game_controller.gd`, `SKIP_KEYS`); the fight screen's leaderboard opens with Tab or a tap on your portrait (`glass_screen.gd`; the tap was not tried). | Reading `src/game/game_controller.gd` and `src/screens/glass_screen.gd` |
| 18 | Start-up | all | The engine logs `WARNING: Property not found: 'xr/shaders/enabled'` on every start, and `WARNING: Failed to load cached shader, recompiling` on a second start. The game carries on. | `logcat.txt`. The tool tolerates the first line in the phone's log only (`PHONE_LOG_TOLERATED` in `phone.py`); it starts the game once, so the second would now fail a run |
| 19 | All | `tablet-16x10` | On the tablet most things clear the limits. Still under 48 dp: Play, Cards and the result's buttons (39 dp tall), the fight screen's cog (39 dp), the card browser roundel (41 dp), Skip (100 x 45 dp). Still under 12 sp: Renown tags (9.3 sp) and "You" on the start screen (10.7 sp). Keyword symbols are 15 dp. One game with no extra gestures was played there, so the pause panel and card browser were not measured. | The `tablet` run's `report.md`; [`tablet-buy-screen.jpg`](shots/tablet-buy-screen.jpg) |
| 20 | All | all | What was checked: at every shape the game's whole 1920 x 1080 picture lies inside the screen (the bars above), and none of the pointer rectangles the probe sampled on the screens reached lies past the picture's edge, apart from finding 11. Reach through a panel, in a scrolled list or under a finger was not checked. The expected change followed the run's taps and swipes for Play, buying, casting a spell from the hand, the tier button, End turn and the cog. Skip was tapped, but a fight also ends by itself, so that tap is not shown to have worked. Text and art were not checked for being cut off. | The tool passed at every shape; "past the edge" lists in `report.md` |

## Where the evidence is

- **Screenshots** named above are in `docs/workstreams/phone/shots/` of the checkout that made
  them, and in `/data/weekend/b1/findings/shots/` on the Optiplex (19 files, 6.5 MB). They are not
  in Git, and not in Cloudflare R2 yet: the Optiplex has no R2 keys. With keys,
  `python tools/assets/assets.py push docs/workstreams/phone/shots` puts them there.
- **The runs** are in `/data/weekend/b1/runs/` on the Optiplex: `final-1` and `final-2` (the
  three phones, twice), `tablet`, and three runs broken on purpose (`final-break-*`). Each has `report.md` (every
  size measured), `<shape>/shots/`, `<shape>/probe/*.json` (what the game said was on screen)
  and `<shape>/logcat.txt`.
- **To run it again:** `tools/phone/phone` ([README](../../../tools/phone/README.md)), about
  half an hour for the three phone shapes.
