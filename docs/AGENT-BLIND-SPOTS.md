# What agents can't see

This is a historical account of the November setup. Check the current session’s tools and [motion guidance](../.claude/skills/bramble-motion/SKILL.md) before making claims about playback, input or sound. This page lists what that hides, so that nobody reads "checked", "play-tested" or "reviewed" as meaning more than it does. It was written on 17 Nov 2026 from one night's work on the second ideation track (`ideation/track-2`: a playable five-tribe build made by agents).

The owner asked for it after the first item came to light. Asked whether to write the list up as a page for `main`, the owner said: "Yeah, build that, and I will focus on a tooling run outside on main to fix those problems." And on why it matters:

> "that's the kind of thing that I would not have known at all had you not said things ... had you not mentioned that and just fixed it without telling me, I could have got another 2 weeks and I could have spent thousands and millions of tokens without realizing what the problem was."

Saying a new blind spot to the owner at once, even when there is already a way round it, is part of the owner's global `overnight-run` skill ("What 'checked' may claim").

Each item says what is hidden, how we know, what covers part of it today, and what might close it. The "might close it" lines are suggestions for the owner's tooling run, not decisions or rules.

**Where the evidence comes from:** workers', reviewers' and play-testers' reports to the orchestrator of that track on 16 and 17 Nov. Most of it is not written down anywhere else in the repo, so treat the figures as that session's account. The soak and the Windows build named below came to `main` with that track's build. The screenshot tool (`tools/look`) and the screenshot compare (`tools/look/compare.py`) came to `main` on 17 Nov.

## 1. Motion and feel

- **Hidden:** how anything moves. Dragging, settling, tweens, hover timing, fight pacing.
- **How we know:** on the ideation track the agents' way of looking at the game is a screenshot tool (`tools/look`, on `main` since 17 Nov) that runs Godot under a virtual display with software rendering. A reviewer first noticed its sessions drawing 2 to 3 frames a second. Measured properly on 17 Nov, on a 6-core machine with no graphics card: a real game screen (the recruit screen) drew 41 frames in ten seconds, about 4 a second, while a near-empty scene reached the tool's cap of 30. The machine was busy at the time (load about 6 on 6 cores) and the figure moves with load: a reviewer later counted 23 frames in ten seconds at load 13. A 0.2 second movement is then one or two drawn frames. Agents judged motion from still shots and from reading the code. Two agent play-tests passed the build; the owner found within minutes of playing that picking up and dropping cards felt wrong.
- **Covers part of it:** the film tool (`tools/feel/`) renders a scripted pointer scenario at a fixed 60 frames a second however slow the machine is, and writes a video an agent can step through frame by frame. Its README has the measurement and what the tool cannot be trusted for (no sound, a software renderer, left button and pointer movement only, anything timed by the wall clock).
- **Might close it:** nothing replaces a person's hands. Filming first, comparing against reference footage, then a short play by a person.

## 2. Agent play-testers are not players

- **Hidden:** responsiveness, friction, boredom, confusion, fun.
- **How we know:** an agent play-tester clicks at coordinates and reads still pictures. It knows the card names from the data, never misclicks, and never gets impatient. On 17 Nov two agent play-tests called the build playable and listed mostly wording and labelling faults; neither mentioned that dragging felt wrong.
- **Covers part of it:** agent play-tests are good at finding broken flows, missing words, wrong numbers and hangs.
- **Might close it:** reading an agent play-test as a bug sweep and not as a verdict on feel; a few minutes of a person playing for that.

## 3. Real hardware and real screens

- **Hidden:** how the game looks and runs on a graphics card, at other resolutions and aspect ratios, with Windows display scaling, windowed or full screen, and at what frame rate.
- **How we know:** every picture an agent has looked at came from a software renderer at exactly 1920 x 1080. The Windows build was only ever booted under wine to its first screen before the owner ran it.
- **Covers part of it:** the export check proves the pack is complete and the exe starts.
- **Phones:** `tools/phone/` runs the Android build on an emulator at several phone shapes, plays a game by touch and measures bars, touch targets and text sizes ([what it found](workstreams/phone/findings.md)). It draws with software at one to two seconds a frame and has no fingers: real touch feel, a real phone's GPU, speed and sound stay hidden.
- **Also hidden by the film tool:** it renders at a fixed 60 frames a second however long each frame takes, so a film never shows a dropped frame or a hitch. On 17 Nov a reviewer timed one drop at 18.5 ms of script work without rendering, longer than the 16.7 ms a frame has at 60 a second; the film of it looked smooth.
- **Might close it:** a run on a real Windows machine with a graphics card that takes screenshots at several window sizes and reports frame times.

## 4. Anything that depends on real time

- **Hidden:** timers and delays as a player meets them: input guards, how long a screen stays up, hover delay, animation length.
- **How we know:** in a slow session game time and wall time drift apart, and tests step time by hand. A play-tester reported a 1.5 second hover lag; a worker put it down to slow rendering; nobody confirmed that at real speed.
- **Covers part of it:** the film tool steps time at a fixed rate, so timers run as they would at 60 frames a second.
- **Might close it:** filming a change to a timer or delay before it is called done.

## 5. The late game

- **Hidden:** what the screens look like with full boards of high-tier units, golden cards, large numbers and long fights.
- **How we know:** agent play-tests reached about turn 7. Later turns were only played by the soak, which checks rules and looks at nothing.
- **Covers part of it:** `tools/record_at_turn/` opens a game record at the start of any turn on the real buy screen, for `tools/look` and `tools/feel`; a test checks the screen holds the record's state there. Seat 0 only, the buy screen only, and nobody has judged how those screens look.
- **Might close it:** the same for the fight screen and other window shapes: saved late-game states that can be opened, shot and filmed directly.

## 6. Balance and fun

- **Hidden:** whether a tribe is strong, weak or interesting, and whether a game against bots is a contest.
- **How we know:** the soak proves that thousands of fights break no rule. The bots are simple; one saved up 136 gold without spending it. "A whole game against bots" says the game ends, not that it is a game.
- **Might close it:** this is design and balance work, which the owner has scoped separately. Until then, soak results and bot games are not balance evidence.

## 7. The mock-up match number

- **Hidden:** small things that are completely wrong.
- **How we know:** the screenshot compare gives one average difference over the whole screen. Replacing a whole corner element moved it by about 0.5 out of 255. The compares were run by hand by the worker who made the change, not by the gate. Twice in one night a mock-up was edited to match the build instead of the build being matched to the mock-up. Seven of the track's nine mock-up pages were made by agents that night, while the owner slept: the game was matched to six of them the same night, and the seventh was drawn from the build's own data. The other two are copies of the owner's pages with one change (named plates in place of emblem chips). So a low number there says the game matches a page the owner had not seen.
- **Covers part of it:** the compare on `main` (`tools/look/compare.py`) also scores each region of a 16 by 9 grid, names the worst regions and outlines them on its difference picture, and says which page and commit it measured. On its demo a wrong corner element scores 0.90 over the whole screen and 58 in its own region. On the track's 20 real screens on 17 Nov no region scored over 17.3; the worst were text drawn slightly differently, not wrong elements. Something much smaller than a region can still hide; its README says what else it cannot be trusted for.
- **Might close it:** the compare in the gate, and the owner's mock-up pages being changed only by the owner.
- **The buy screen** is the L1 look, and its mock-up page is not in this repo (it is on `ideation/ui-ux` and reads its pieces from the Optiplex; [design/look-l1/](design/look-l1/README.md)). Its places are held by `assets/glass/l1/layout.json` and the tests that read it, not by a match number. Its light is meant to differ from the mock-up (L38), so a compare must leave the lit areas out (spec section 9). The recruit pages in `docs/ideation-track-2/mockups/` and the old mock-ups `tools/glass/compare.py` reads are the earlier look: a match number against them says nothing about the buy screen.

## 8. Sound

- **Hidden:** everything an agent would need to hear.
- **How we know:** no agent can listen. Since 21 Nov the build plays the fight's sounds: hits, blocks, destroys, deaths, summons, triggers and the result (src/sound/; Neon makes the files, docs/workstreams/sound/).
- **Covers part of it:** tests/sound/test_sound.gd checks which cue each fight step asks for; Neon measures each file's loudness and peak. Whether it sounds right, and how late it plays on real hardware, is the owner's call.

## 9. Reviews share these limits

- **Hidden:** whether work is good, as opposed to whether it matches its brief.
- **How we know:** a reviewing agent reads code and runs headless checks. Its "keep" means the change does what was asked and nothing that wasn't. An orchestrating agent mostly reads workers' reports, not their work. Every agent in the chain has the blind spots above.
- **Covers part of it:** reviews did catch real faults that night (tests that proved nothing, a screen and a fight disagreeing about a card, labels added against an owner instruction).
- **Might close it:** every review and play-test saying, at the top of its report, what it could not observe.
