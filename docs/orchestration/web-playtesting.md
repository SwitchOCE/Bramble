# Private web playtesting

**Ready to initiate.** The owner should be able to open one bookmark, sign in, see which revision is running and finish a match without a terminal. Make first load and the wait for a tested change shorter. [STATUS](../STATUS.md) sets the priority. Start only on the owner's go-ahead.

## Start with the largest uncertainty

Reproduce the web export from a clean checkout of the current game. The disposable experiment on `1b0bd8b1` used [Godot 4.7.2](../../tools/versions.env), Compatibility, the single-threaded release template and a temporary Web preset with the [desktop data filters](../../export_presets.cfg). It included the project settings, icon, `src/` and `assets/`. No Web preset or hosting was installed. The export reached turn two in headless Chromium after a drag purchase and a fight. Use the Godot game for all measurements.

Prove an ordinary desktop browser can finish a match before investing in hosting. Check the opening gesture starts audio, the music loops across shops and fights, and mute and volume work. The initial run logged autoplay and audio timing warnings. Compare with desktop playback on speakers. Check [web audio limitations](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) and the [mixer](../../src/sound/sound_player.gd) before changing the mix. Exercise loading, practice and retry with the [background reader](../../src/table/trial.gd) and [field generation](../../src/table/field.gd). If single-threaded play stalls, test the serial path or a threaded build with isolation headers. Surface any persistent loss of responsiveness or fidelity before accepting a compromise.

## Make the download smaller

- Reproduce the baseline and report actual bytes over the network, cold time to an interactive shop and repeat load on the same browser, device and connection. The trial produced 139,512,436 bytes of game data and 39,514,754 bytes of WebAssembly. Local gzip brought these to 130.6 and 9.6 MiB respectively. Measure real transfers separately.
- Rank files in the exported pack. The local import cache suggests starting with unit paintings and glass textures. Try web-only compression and appropriate resolution or mipmaps on a representative group first. Compare card faces, inspection art, text and the room at play size. Keep originals and native exports intact. Check dynamic loads and [pack contents](../../tools/checks/pack_contents.py) before excluding anything. The trial already omitted tests and tools.
- Serve compressed engine files with correct types and cache unchanged content across revisions. Measure a warm reload and a code-only update. Aim to halve the roughly 140 MiB compressed starting point. This is an initial engineering target. Report the best measured result and remaining costs if further savings visibly damage Rose Window or disrupt play.

## Shorten the wait for a tested change

The [Rose Window CI run](https://github.com/SwitchOCE/Bramble/actions/runs/49523293886/job/152468376856) spent 145 seconds on 1,291 GUT tests across four shards, 63 on simulations, 59 on formatting and lint, and 28 on import. The [preceding gameplay run](https://github.com/SwitchOCE/Bramble/actions/runs/49242934851/job/151493806417) was faster. Both skipped the feel check. The newer log reports missing FFmpeg.

1. Profile [the workflow](../../.github/workflows/ci.yml) and [check script](../../scripts/check.sh) on representative UI, rules and docs changes. Identify slow suites, redundant setup, uneven shards and checks tied to retired screens. Verify which routes still ship, including practice, recorded games and retries.
2. Reduce repeated work and run independent checks concurrently where useful. Consolidate duplicate cases or retire obsolete assertions with evidence of what they guarded and what still covers live behaviour. Move expensive checks to relevant changes or an explicit full run where justified. Keep the full gameplay integration check and complete game required by [the project guide](../../CLAUDE.md). Preserve the docs shortcut and use full coverage when scope is unclear.
3. Compare elapsed time and runner minutes before and after on equivalent inputs. Show a faster routine UI change and demonstrate that representative broken game, packaging and replay cases still fail the right checks. Make skipped checks visible. Ensure relevant visual changes get a working rendered check. Keep CI improvements in a separate PR so reviewers can assess the coverage changes.

## Give the owner one reliable URL

Use a dedicated private [R2 bucket](https://developers.cloudflare.com/r2/api/workers/workers-api-reference/) and a Worker behind [Cloudflare Access](https://developers.cloudflare.com/workers/configuration/routing/workers-dev/). The game pack exceeds the [Pages file limit](https://developers.cloudflare.com/pages/platform/limits/). Prefer an approved email sign-in. Verify account access and any cost early. Keep credentials, personal addresses and distribution details out of Git. Use a separate deployment identity limited to the playtest. Keep existing art storage separate.

- Protect the game and every asset before uploading the real build. Verify signed-out and unapproved requests cannot retrieve the page, pack or engine through any address, including previews and storage endpoints. Keep the bucket private. Never expose deployment secrets to pull request code or publish the game as a public CI artifact.
- After relevant changes merge into `main`, build that exact commit, run the web checks and upload a versioned candidate. Promote it only after it passes. Show the revision without obscuring play. Keep a running game on one revision and let a refresh load the latest successful build. Prove a failed or superseded deployment leaves the good version live and demonstrate rollback.
- If access or a spending decision is missing, finish the local build, optimisation, CI work and deployment rehearsal. Report the exact remaining setup privately. A local rehearsal leaves hosted acceptance open.

## Review and stop

Hand over the private bookmark, revision, measured size and CI changes, and anything still unverified. Demonstrate a clean sign-in, full match, review, retry and Play again in desktop Chromium. Ask the owner to try [One Bad Apple](../design/shop-experiment.md#13-december--one-bad-apple) at normal speed and judge the art, swap, upgrade control and sound. Update [the checkpoint](../STATUS.md) with proof and pending decisions.

Return to the Rose Window review after this milestone. Keep gameplay and economy fixed. Leave mobile tuning until desktop play works and a device test identifies a need. Public release and wider distribution require a separate decision.
