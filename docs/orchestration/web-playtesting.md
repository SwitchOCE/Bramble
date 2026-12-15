# Private web playtesting

**15 December 2026 · [Web build](https://github.com/SwitchOCE/Bramble/pull/291) and [CI cleanup](https://github.com/SwitchOCE/Bramble/pull/290).** The owner chose “Unlisted link, no sign-in. Anyone with the link can play”. This replaces the sign-in and email requirements in the original brief below. Keep the actual bookmark and distribution details out of Git. See [operation and rollback](web-operations.md).

## What changed

On the hosted single-threaded browser build `7216dc55`, game 498344 finished on turn six. See boards opened the loss to Old Mother Mousewife. Retry returned to the turn-five Keepsake choice, the game finished again and Play again dealt game 391481. The original local export also finished a match and retried turn four. A prepared shop stayed at zero of seven opponents for over 40 seconds while it waited for threads. The serial fallback now reaches One Bad Apple on turn seven. Ordinary Play still uses live rivals. No changes to native texture imports, rules or economy.

The default Web Audio sample path measured silence at the destination even after Play. Web exports now stream through the game mixer. An analyser measured music in shops and combat, silence on mute, lower output after moving the slider down and signal past the 96-second loop. A human comparison on speakers remains open.

[CI cleanup](https://github.com/SwitchOCE/Bramble/pull/290) landed as `bcd0aff9` and [web play](https://github.com/SwitchOCE/Bramble/pull/291) as `9265ce99`. The Worker refused requests without the bookmark for HTML, JavaScript, WebAssembly and pack parts. Previews and public bucket access were disabled. A missing release and an update with an obsolete ETag both left the live page and its ETag unchanged. The [automatic deployment from main](https://github.com/SwitchOCE/Bramble/actions/runs/49532056575) promoted `9265ce99`. The open shop remained on `7216dc55` and still accepted a purchase. The live rollback restored `7216dc55`, then the verified current release returned to `9265ce99`. Both switches preserved the workflow run number and invalidated stale ETags.

The browser test checks the revision after shop loading because Godot replaces the initial HTML title during startup.

### Browser measurements

The Optiplex ran desktop Chromium at 1280 × 720 with a persistent profile. DevTools emulated a 50 Mbit/s download and 25 ms latency against loopback HTTP. The figures are individual observations of navigation through Play to two frames after the first shop became ready. Transfer sizes are Resource Timing totals, including the browser's header allowance. They are not a prediction of internet performance.

| Visit | Bytes transferred | Seconds to shop |
| --- | ---: | ---: |
| Original cold | 147,218,280 | 73.7 |
| Original repeat | 136,943,364 | 69.9 |
| Optimised cold | 53,432,797 | 26.7 |
| Optimised repeat | 10,430 | 12.8 |
| After the serial loading code change | 5,603,602 | 15.1 |
| Repeat after the change | 10,430 | 13.6 |

The code change reused the engine and 11 of 14 pack parts. The final cold package adds 73 bytes to the measured cold transfer. Cache capacity matters. An ephemeral profile fetched the engine again on a repeat visit, about 10 MB. On unthrottled loopback it reached the shop in 8.0 s before compression and 10.0 s after. The main gain is network transfer.

Unit paintings accounted for 94,125,850 bytes and glass paintings for 22,783,957. The web import brought them to 18,841,712 and 4,355,433 bytes. The clean original pack had 139,512,436 bytes. The serial web export had 45,800,052. All 896 resource paths remained. On seven paintings, quality 0.88 at full resolution with mipmaps gave a mean absolute channel difference of 0.93 out of 255 at 130 px and 1.32 at 260 px. A 420 × 750 limit at quality 0.95 did worse at both sizes. Room, type, controls and audio kept their source assets.

### CI measurements

| Hosted run | Elapsed from first job to last | Sum of runner minutes |
| --- | ---: | ---: |
| [Rose Window baseline](https://github.com/SwitchOCE/Bramble/actions/runs/49523293886) | 359 s | 5.93 |
| [Full check](https://github.com/SwitchOCE/Bramble/actions/runs/49530066876) | 264 s | 4.35 |
| [Presentation check](https://github.com/SwitchOCE/Bramble/actions/runs/49530273879) | 239 s | 3.93 |

Both new runs used the same game code and 1,291 tests with 37,386 assertions. Times exclude queueing and billing rounding. Runner speed varies. The [earlier gameplay run](https://github.com/SwitchOCE/Bramble/actions/runs/49242934851) took 274 s and 4.50 runner minutes. The [docs shortcut](https://github.com/SwitchOCE/Bramble/actions/runs/49526997516) used nine seconds. Scope tests cover docs, presentation, rules, renames and unknown input.

The longest baseline shard took 140 s versus 78, 87 and 102 s. Keep all suites because recorded games, Practice and retry still ship. Overlap independent work on one runner. Only known presentation changes skip the bot soak. The film and both shader checks now run. The faster play driver exposed a WAV still playing when Godot quit. Waiting for the final deal cue resolved the leak without suppressing warnings.

In isolated negative checks a hidden Play button failed the launch check even with a zero engine exit. Removing a recorded scene, imported art or a raw clip failed packaging. Changing a recorded purchase to a freeze failed replay on turn two. A required rendered check returning “unavailable” failed the CI group.

## Original brief

### Start with the largest uncertainty

Reproduce the web export from a clean checkout of the current game. The disposable experiment on `1b0bd8b1` used [Godot 4.7.2](../../tools/versions.env), Compatibility, the single-threaded release template and a temporary Web preset with the [desktop data filters](../../export_presets.cfg). It included the project settings, icon, `src/` and `assets/`. No Web preset or hosting was installed. The export reached turn two in headless Chromium after a drag purchase and a fight. Use the Godot game for all measurements.

Prove an ordinary desktop browser can finish a match before investing in hosting. Check the opening gesture starts audio, the music loops across shops and fights, and mute and volume work. The initial run logged autoplay and audio timing warnings. Compare with desktop playback on speakers. Check [web audio limitations](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) and the [mixer](../../src/sound/sound_player.gd) before changing the mix. Exercise loading, practice and retry with the [background reader](../../src/table/trial.gd) and [field generation](../../src/table/field.gd). If single-threaded play stalls, test the serial path or a threaded build with isolation headers. Surface any persistent loss of responsiveness or fidelity before accepting a compromise.

### Make the download smaller

- Reproduce the baseline and report actual bytes over the network, cold time to an interactive shop and repeat load on the same browser, device and connection. The trial produced 139,512,436 bytes of game data and 39,514,754 bytes of WebAssembly. Local gzip brought these to 130.6 and 9.6 MiB respectively. Measure real transfers separately.
- Rank files in the exported pack. The local import cache suggests starting with unit paintings and glass textures. Try web-only compression and appropriate resolution or mipmaps on a representative group first. Compare card faces, inspection art, text and the room at play size. Keep originals and native exports intact. Check dynamic loads and [pack contents](../../tools/checks/pack_contents.py) before excluding anything. The trial already omitted tests and tools.
- Serve compressed engine files with correct types and cache unchanged content across revisions. Measure a warm reload and a code-only update. Aim to halve the roughly 140 MiB compressed starting point. This is an initial engineering target. Report the best measured result and remaining costs if further savings visibly damage Rose Window or disrupt play.

### Shorten the wait for a tested change

The [Rose Window CI run](https://github.com/SwitchOCE/Bramble/actions/runs/49523293886/job/152468376856) spent 145 seconds on 1,291 GUT tests across four shards, 63 on simulations, 59 on formatting and lint, and 28 on import. The [preceding gameplay run](https://github.com/SwitchOCE/Bramble/actions/runs/49242934851/job/151493806417) was faster. Both skipped the feel check. The newer log reports missing FFmpeg.

1. Profile [the workflow](../../.github/workflows/ci.yml) and [check script](../../scripts/check.sh) on representative UI, rules and docs changes. Identify slow suites, redundant setup, uneven shards and checks tied to retired screens. Verify which routes still ship, including practice, recorded games and retries.
2. Reduce repeated work and run independent checks concurrently where useful. Consolidate duplicate cases or retire obsolete assertions with evidence of what they guarded and what still covers live behaviour. Move expensive checks to relevant changes or an explicit full run where justified. Keep the full gameplay integration check and complete game required by [the project guide](../../CLAUDE.md). Preserve the docs shortcut and use full coverage when scope is unclear.
3. Compare elapsed time and runner minutes before and after on equivalent inputs. Show a faster routine UI change and demonstrate that representative broken game, packaging and replay cases still fail the right checks. Make skipped checks visible. Ensure relevant visual changes get a working rendered check. Keep CI improvements in a separate PR so reviewers can assess the coverage changes.

### Give the owner one reliable URL

Use a dedicated private [R2 bucket](https://developers.cloudflare.com/r2/api/workers/workers-api-reference/) and a Worker behind [Cloudflare Access](https://developers.cloudflare.com/workers/configuration/routing/workers-dev/). The game pack exceeds the [Pages file limit](https://developers.cloudflare.com/pages/platform/limits/). Prefer an approved email sign-in. Verify account access and any cost early. Keep credentials, personal addresses and distribution details out of Git. Use a separate deployment identity limited to the playtest. Keep existing art storage separate.

- Protect the game and every asset before uploading the real build. Verify signed-out and unapproved requests cannot retrieve the page, pack or engine through any address, including previews and storage endpoints. Keep the bucket private. Never expose deployment secrets to pull request code or publish the game as a public CI artifact.
- After relevant changes merge into `main`, build that exact commit, run the web checks and upload a versioned candidate. Promote it only after it passes. Show the revision without obscuring play. Keep a running game on one revision and let a refresh load the latest successful build. Prove a failed or superseded deployment leaves the good version live and demonstrate rollback.
- If access or a spending decision is missing, finish the local build, optimisation, CI work and deployment rehearsal. Report the exact remaining setup privately. A local rehearsal leaves hosted acceptance open.

### Review and stop

Hand over the private bookmark, revision, measured size and CI changes, and anything still unverified. Demonstrate a clean sign-in, full match, review, retry and Play again in desktop Chromium. Ask the owner to try [One Bad Apple](../design/shop-experiment.md#13-december--one-bad-apple) at normal speed and judge the art, swap, upgrade control and sound. Update [the checkpoint](../STATUS.md) with proof and pending decisions.

Return to the Rose Window review after this milestone. Keep gameplay and economy fixed. Leave mobile tuning until desktop play works and a device test identifies a need. Public release and wider distribution require a separate decision.
