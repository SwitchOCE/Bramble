# Unlisted web playtest

Open the bookmark supplied privately. Anyone who has it can play. The tab title shows
the first ten characters of the revision. Refresh to pick up a new release. An open
game keeps its current code, worklets and art. There is no account or sign-in.

## Reproduce a release

Use a clean checkout, the editor from [versions.env](../../tools/versions.env) and that version's
`web_nothreads_release.zip` export template. Install the pinned Playwright and its
Chromium in a separate tool directory, with `NODE_PATH` set to its node_modules.
Run from the repository root with empty output directories.

```sh
python3 tools/web/build.py build/web
python3 tools/web/package.py build/web build/site "$(git rev-parse HEAD)"
node --test tools/web/*.test.mjs
python3 -m unittest discover -s tools/web
timeout -k 10 600 node tools/web/smoke.cjs build/site
```

Use `--baseline` on the first command for desktop import settings. The builder
copies tracked game inputs into a disposable project, imports only there, mounts
the exported pack in an empty project and checks both launch scenes and dynamic
data. Changes to the art imports stay in the copy. The pack is split
on file boundaries, compressed and reassembled before starting Godot. The
browser can reuse unchanged parts. The smoke test runs the Worker locally with
a temporary bookmark and checks the ordinary shop, music during a 350 ms stall,
looping, mute, unmute and turn seven of One Bad Apple. To repeat it in Opera GX,
set `BRAMBLE_BROWSER` to the absolute path of the Opera GX executable for the
last command. For a release review, also finish a match, choose See boards,
retry, finish again and choose Play again.

## Browser audio

Keep Web Audio sample playback on the single-threaded export. Streaming from
the game mixer ran out of frames in Opera GX during ordinary shop rendering.
Grow the audio bus array in [SoundPlayer](../../src/sound/sound_player.gd)
so Godot 4.7.2 keeps Master connected. Samples follow bus volume and mute.
Godot's native limiter and left/right panning effects only apply to the native mix.

Orchard Light, both fight scores and both room recordings loop from start to finish.
A fight starts partway into its opening bar. Subsequent laps use the entire track.
[Packaging](../../tools/web/package.py) enables looping on the browser source
because Godot restarts it on the game thread after playback ends. Review this
step when upgrading Godot or adding a loop with custom start or end points.
To listen for a gap, pause in the first shop and let the score play past 96 seconds.

## Updates and rollback

[Private playtest](../../.github/workflows/playtest.yml) runs without deployment
credentials on web tooling PRs. Relevant changes on main build and test the exact
merge revision. Only the final publish step receives the two secrets from the
main-only `playtest` environment. No game is attached to an Actions run.

Every upload is read back and compared before the live HTML can change. A failed
check leaves the last page in place. A changed main tip, a superseding run or
a changed live ETag prevents a stale update. The first complete receipt for a
revision fixes its bytes, including nondeterministic Godot scene IDs. A later
run for that revision rechecks those bytes. Preserve older objects while old
tabs or rollback targets need them.

To restore a verified version, run **Private playtest** on main with its full
40-character commit in **rollback**. A blank input builds current main. Use
that if main advanced during an upload. Set the repository variable
`PLAYTEST_ENABLED` to `false` to suspend future publication. Review storage
before expanding distribution. There is no automatic deletion.

## Operator setup

Deploy [worker.mjs](../../tools/web/worker.mjs) separately with a dedicated private R2 binding
named `GAME`. Disable previews, public storage endpoints and custom domains.
Supply `HOST` and the SHA-256 digests of two independent random 32-byte keys
encoded as lowercase hex. Hash each hex string as UTF-8. Use `PLAY_HASH` for the
bookmark path and `DEPLOY_HASH` for the publisher. Only the play key belongs
in the bookmark, with a trailing slash. Rotating it invalidates old links.

Set `PLAYTEST_ORIGIN` to the HTTPS origin without a trailing slash and
`PLAYTEST_DEPLOY_KEY` to the deployment key in the protected environment.
Check a harmless file with and without the play link, check the deploy route
refuses the play key and confirm the bucket and previews are closed before
enabling publication. Keep the actual hostname, keys, URL and Wrangler
configuration out of Git, CI logs and screenshots.
