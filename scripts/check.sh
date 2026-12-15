#!/usr/bin/env bash
# The quality gate. Same script locally, in cloud sessions and in CI.
#   ./scripts/check.sh               run every step, stop at the first failure
#   ./scripts/check.sh --keep-going  run every step, report all failures at the end
#   ./scripts/check.sh --ci=full     run independent checks concurrently and require rendering
#   ./scripts/check.sh --ci=ui       as above, omitting only the bot soak (see docs_only.sh)
#   ./scripts/check.sh --serial-tests  run the GUT step in one process
#   ./scripts/check.sh --help        print this help
#   GODOT=/path/to/godot             Godot binary (default: godot on PATH)
# Steps: leftovers, tools, versions, shell, python, format, lint, import, rules, compile, tests, play, feel, soak, records.
# Any problem line in a Godot log fails its step (scripts/godot_log.sh says what counts, and
# tools/checks/log_allowlist.txt lists the known engine noise it tolerates). Logs: build/check/.
set -uo pipefail
# A desktop session's input-method settings make Godot print "Failed to create wd.xic" (and the
# display makes it open a window); neither belongs in a gate run, so they are cleared here.
unset XMODIFIERS GTK_IM_MODULE QT_IM_MODULE DISPLAY

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2
ROOT="$(pwd)"
LOG_DIR="$ROOT/build/check"
mkdir -p "$LOG_DIR"
# build/ holds exports and logs; keep Godot from importing anything in it.
: >"$ROOT/build/.gdignore"

# shellcheck source=tools/versions.env
. "$ROOT/tools/versions.env"

GODOT="${GODOT:-godot}"
GODOT_TIMEOUT=600
GD_DIRS=(src tools/checks tools/look tools/feel tools/record_at_turn tools/phone)
CI_SCOPE=""
KEEP_GOING=0
SERIAL_TESTS=0
for option in "$@"; do
  case "$option" in
    --keep-going) KEEP_GOING=1 ;;
    --ci=full | --ci=ui) CI_SCOPE="${option#*=}"; KEEP_GOING=1 ;;
    --serial-tests) SERIAL_TESTS=1 ;;
    -h | --help)
      sed -n '2,/^set /{/^#/s/^# \{0,1\}//p}' "$ROOT/scripts/check.sh"
      exit 0
      ;;
    *)
      echo "unknown option: $option (try --help)"
      exit 2
      ;;
  esac
done

if [ -t 1 ]; then
  RED=$'\e[31m' GREEN=$'\e[32m' BOLD=$'\e[1m' RESET=$'\e[0m'
else
  RED="" GREEN="" BOLD="" RESET=""
fi

FAILED=()
PASSED=()
SKIPPED=()

# run_step <name> <function>   (a function that returns 77 could not run here: skipped, not passed)
run_step() {
  local name="$1" fn="$2" start status=0
  echo "${BOLD}==> ${name}${RESET}"
  start=$SECONDS
  "$fn" || status=$?
  if [ "$status" -eq 77 ] && [ -n "$CI_SCOPE" ]; then
    echo "Required CI check could not run"
    status=1
  fi
  if [ "$status" -eq 0 ]; then
    echo "${GREEN}PASS${RESET} ${name} ($((SECONDS - start))s)"
    PASSED+=("$name")
  elif [ "$status" -eq 77 ]; then
    echo "${BOLD}SKIP${RESET} ${name}"
    SKIPPED+=("$name")
  else
    echo "${RED}FAIL${RESET} ${name} ($((SECONDS - start))s)"
    FAILED+=("$name")
    if [ "$KEEP_GOING" -eq 0 ]; then
      summary
      exit 1
    fi
  fi
  echo
  return "$status"
}

# CI has four CPUs. Keep one runner, run only independent steps together,
# and collect each result even when a sibling fails. Local runs stay serial.
run_group() {
  local name index
  local -a names=("$@") pids=()
  for name in "$@"; do
    if [ -z "$CI_SCOPE" ]; then
      run_step "$name" "step_$name"
    else
      run_step "$name" "step_$name" >"$LOG_DIR/group-$name.log" 2>&1 &
      pids+=("$!")
    fi
  done
  for index in "${!pids[@]}"; do
    name="${names[index]}"
    if wait "${pids[index]}"; then
      PASSED+=("$name")
    else
      FAILED+=("$name")
    fi
    cat "$LOG_DIR/group-$name.log"
  done
}

summary() {
  echo "${BOLD}==> Summary${RESET}"
  [ "${#PASSED[@]}" -gt 0 ] && echo "${GREEN}passed:${RESET} ${PASSED[*]}"
  [ "${#SKIPPED[@]}" -gt 0 ] && echo "${BOLD}skipped (could not run here):${RESET} ${SKIPPED[*]}"
  [ "$CI_SCOPE" = ui ] && echo "skipped (presentation only): soak"
  if [ "${#FAILED[@]}" -gt 0 ]; then
    echo "${RED}failed:${RESET} ${FAILED[*]}  (logs: build/check/)"
  elif [ "${#SKIPPED[@]}" -gt 0 ]; then
    echo "${GREEN}check.sh: no step failed${RESET}; ${#SKIPPED[@]} skipped"
  elif [ "$CI_SCOPE" = ui ]; then
    echo "${GREEN}check.sh: presentation checks passed${RESET}"
  else
    echo "${GREEN}check.sh: all steps passed${RESET}"
  fi
}

# shellcheck source=scripts/godot_log.sh
. "$ROOT/scripts/godot_log.sh"
godot_log_init "$LOG_DIR"
problems() { godot_log_problems "$1"; }

# Strips ANSI colour codes (GUT colours its log).
strip_ansi() { sed $'s/\e\\[[0-9;]*m//g' "$@"; }

step_leftovers() {
  "$ROOT/scripts/leftovers.sh" | tee "$LOG_DIR/leftovers.log"
}

# Tools are present and at the versions tools/versions.env pins, so results match CI.
step_tools() {
  local ok=0 tool got
  for tool in "$GODOT" gdformat gdlint python3 ruff shellcheck; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      echo "missing tool: $tool (docs/CLOUD_SETUP.md lists how each is installed)"
      ok=1
    fi
  done
  [ "$ok" -eq 0 ] || return 1
  got="$(timeout -k 10 15 "$GODOT" --headless --version 2>/dev/null | head -n1)"
  case "$got" in "${GODOT_VERSION}.stable"*) ;; *) echo "godot is '$got', pinned ${GODOT_VERSION}"; ok=1 ;; esac
  got="$(gdlint --version 2>&1 | head -n1 | tr -s ' ')"
  [ "$got" = "gdlint ${GDTOOLKIT_VERSION}" ] || { echo "'$got', pinned gdtoolkit ${GDTOOLKIT_VERSION}"; ok=1; }
  got="$(ruff --version)"
  [ "$got" = "ruff ${RUFF_VERSION}" ] || { echo "'$got', pinned ruff ${RUFF_VERSION}"; ok=1; }
  [ "$ok" -eq 0 ] && echo "godot ${GODOT_VERSION}, gdtoolkit ${GDTOOLKIT_VERSION}, ruff ${RUFF_VERSION}, $(shellcheck --version | grep -E '^version')"
  return "$ok"
}

# Every pin agrees with tools/versions.env (tools/checks/versions.py).
step_versions() {
  python3 tools/checks/versions.py
}

step_shell() {
  shellcheck -x scripts/*.sh tools/look/look tools/look/demo.sh tools/feel/film tools/feel/check.sh tools/phone/phone
}

# Python under tools/checks, tools/look, tools/feel, tools/glass and tools/phone (config: ruff.toml): lint, formatting, unit tests.
step_python() {
  ruff check --output-format concise || return 1
  ruff format --check 2>&1 | tail -n 20
  local status=${PIPESTATUS[0]}
  [ "$status" -eq 0 ] || { echo "fix with: ruff format"; return "$status"; }
  python3 -m unittest discover -s tools/checks/tests -t . 2>&1 | tail -n 3
  return "${PIPESTATUS[0]}"
}

step_format() {
  gdformat --check "${GD_DIRS[@]}" tests 2>&1 | tail -n 20
  local status=${PIPESTATUS[0]}
  [ "$status" -eq 0 ] || echo "fix with: gdformat ${GD_DIRS[*]} tests"
  return "$status"
}

# Tests have their own rules (tests/gdlintrc); gdlint reads the config from the working directory.
step_lint() {
  gdlint "${GD_DIRS[@]}" || return 1
  (cd tests && gdlint .)
}

# Builds the import cache. The first import after a merge can log script errors from a stale
# class cache (Autobattler toolchain notes 2.7), so a failed first pass gets one more import and
# only the second is judged. Real problems repeat on the second pass.
step_import() {
  local pass log status found
  for pass in 1 2; do
    log="$LOG_DIR/import-$pass.log"
    timeout -k 10 "$GODOT_TIMEOUT" "$GODOT" --headless --import >"$log" 2>&1
    status=$?
    found="$(problems "$log")"
    if [ "$status" -eq 0 ] && [ -z "$found" ]; then
      [ "$pass" -eq 2 ] && echo "second import clean; the first logged problems (stale cache): $LOG_DIR/import-1.log"
      return 0
    fi
    [ "$pass" -eq 1 ] && echo "first import: exit $status, $(wc -l <<<"$found") problem line(s); importing again"
  done
  echo "godot --import exited with $status (full log: $log)"
  [ -n "$found" ] && head -n 40 <<<"$found"
  tail -n 10 "$log"
  return 1
}

# The rules hash must match tools/checks/rules_hash.txt, so a stray edit to the rules files
# fails here rather than at a build's ghost field. A rules change on purpose updates the file
# (scripts/rules_hash.sh --update) in the same commit.
step_rules() {
  "$ROOT/scripts/rules_hash.sh" --check
}

# --import does not compile scripts. Load the game, tests and Godot tools, including league oracles.
step_compile() {
  local log="$LOG_DIR/compile.log" status found
  timeout -k 10 "$GODOT_TIMEOUT" "$GODOT" --headless -s res://tools/checks/compile_all.gd -- \
    "${GD_DIRS[@]/#/res://}" res://tests res://tools/league >"$log" 2>&1
  status=$?
  grep -E "compile_all:" "$log"
  found="$(problems "$log")"
  if [ "$status" -ne 0 ] || [ -n "$found" ]; then
    [ -n "$found" ] && head -n 40 <<<"$found"
    echo "script compilation failed (exit $status, full log: $log)"
    return 1
  fi
}

gut_count() {
  strip_ansi "$1" | sed -n '/= Run Summary/,$p' | sed -nE "s/^$2 +([0-9]+)$/\1/p"
}

check_gut_log() {
  local log="$1" status="$2" found ran
  sed -n '/= Run Summary/,$p' "$log" | strip_ansi
  strip_ansi "$log" | grep -E "^gut_strict: "
  if [ "$status" -ne 0 ]; then
    echo "GUT exited with $status (full log: $log)"
    return 1
  fi
  # GUT skips test scripts that fail to parse and still exits 0.
  # The start-screen tests deliberately trigger G1 and assert each error through GUT.
  found="$(strip_ansi "$log" | problems /dev/stdin | grep -vF \
    'ERROR: Error G1: this build has no ghosts to play against.')"
  if [ -n "$found" ]; then
    head -n 40 <<<"$found"
    echo "test run logged errors or warnings (full log: $log)"
    return 1
  fi
  # Backstop: GUT exits 0 when it collects nothing, and only its [GUT ERROR] line above fails
  # that today. If an upgrade drops that line, a run with no tests still fails here.
  ran="$(gut_count "$log" Tests)"
  if ! [[ "$ran" =~ ^[1-9][0-9]*$ ]]; then
    echo "no tests ran (full log: $log)"
    return 1
  fi
  # The strict hook (risky, pending, no-assert tests) must have run.
  if ! strip_ansi "$log" | grep -E "^gut_strict: ok" >/dev/null; then
    echo "risky/pending hook did not run (tools/checks/gut_strict_hook.gd, full log: $log)"
    return 1
  fi
  # Per-case risky lines the hook cannot see (a parameterized case that asserted nothing).
  if strip_ansi "$log" | grep -E "\[Risky\]"; then
    echo "GUT logged risky tests (full log: $log)"
    return 1
  fi
}

step_tests() {
  local log="$LOG_DIR/gut.log" status=0 hook jobs
  # GUT hangs when post_run_script is missing; fail fast instead.
  hook=$(python3 -c 'import json; print(json.load(open(".gutconfig.json")).get("post_run_script", ""))')
  if [ -z "$hook" ] || [ ! -f "${hook#res://}" ]; then
    echo ".gutconfig.json post_run_script '$hook' is missing (expected res://tools/checks/gut_strict_hook.gd)"
    return 1
  fi
  jobs="$(nproc 2>/dev/null || echo 1)"
  if [ "$SERIAL_TESTS" -eq 1 ] || [ "$jobs" -le 1 ]; then
    timeout -k 10 "$GODOT_TIMEOUT" "$GODOT" --headless -s addons/gut/gut_cmdln.gd >"$log" 2>&1 || status=$?
    check_gut_log "$log" "$status"
    return
  fi
  [ "$jobs" -le 4 ] || jobs=4
  step_test_shards "$jobs"
}

step_test_shards() (
  local jobs="$1" state logs plan log config shard dir index status failed=0 tests asserts
  local total_tests=0 total_asserts=0
  local -a pids=() shard_logs=() running=()
  # Forward cancellation to our shard timeouts, which run in their own process groups.
  trap 'mapfile -t running < <(jobs -pr)
    if [ "${#running[@]}" -gt 0 ]; then kill "${running[@]}" 2>/dev/null; wait; fi
    exit 1' INT TERM
  mkdir -p "$ROOT/build/test-records" || return 1
  state="$(mktemp -d "$ROOT/build/test-records/gut.XXXXXX")" || return 1
  logs="$LOG_DIR/${state##*/}"
  mkdir -p "$logs" || return 1
  plan="$logs/plan.log"
  if ! XDG_DATA_HOME="$state/planner" timeout -k 10 30 "$GODOT" --headless -s res://tools/checks/gut_shards.gd -- "$logs" "$jobs" >"$plan" 2>&1 ||
      [ -n "$(problems "$plan")" ]; then
    cat "$plan"
    echo "GUT shard planning failed (full log: $plan)"
    return 1
  fi
  cat "$plan"
  local -a configs=("$logs"/shard-*.json)
  if [ ! -f "${configs[0]}" ]; then
    echo "GUT shard planning produced no configs (full log: $plan)"
    return 1
  fi
  for config in "${configs[@]}"; do
    shard="${config##*/}"
    shard="${shard%.json}"
    dir="$state/$shard"
    if ! mkdir -p "$dir"/{data,config,cache,records}; then
      failed=1
      break
    fi
    log="$logs/$shard.log"
    XDG_DATA_HOME="$dir/data" XDG_CONFIG_HOME="$dir/config" XDG_CACHE_HOME="$dir/cache" \
      BRAMBLE_TEST_RECORDS="res://build/test-records/${state##*/}/$shard/records" \
      timeout -k 10 "$GODOT_TIMEOUT" "$GODOT" --headless -s addons/gut/gut_cmdln.gd \
        "-gconfig=$config" >"$log" 2>&1 &
    pids+=("$!")
    shard_logs+=("$log")
  done
  for index in "${!pids[@]}"; do
    status=0
    wait "${pids[index]}" || status=$?
    log="${shard_logs[index]}"
    echo "==> GUT ${log##*/}"
    if ! check_gut_log "$log" "$status"; then
      failed=1
      continue
    fi
    tests="$(gut_count "$log" Tests)"
    asserts="$(gut_count "$log" Asserts)"
    if ! [[ "$asserts" =~ ^[1-9][0-9]*$ ]]; then
      echo "GUT did not report an assertion count (full log: $log)"
      failed=1
      continue
    fi
    total_tests=$((total_tests + tests))
    total_asserts=$((total_asserts + asserts))
  done
  [ "$failed" -eq 0 ] || return 1
  echo "GUT total: $total_tests tests, $total_asserts asserts (${#pids[@]} shards)"
)

# The project's default Play button, a real purchase and fight, a different Keepsake on
# retry, then a fresh game. Use a new user directory so local settings and runs cannot help.
step_play() (
  local log="$LOG_DIR/play.log" status=0 home
  home="$(mktemp -d "$LOG_DIR/play.XXXXXXXX")" || return 1
  trap 'rm -r -- "$home"' EXIT
  export XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" XDG_CACHE_HOME="$home/cache"
  timeout -k 10 180 "$GODOT" --headless --fixed-fps 15 --quit-after 3000 \
    res://tools/checks/play.tscn >"$log" 2>&1 || status=$?
  if [ "$status" -ne 0 ] || [ -n "$(problems "$log")" ] ||
    ! grep -q '^boot: main scene ready$' "$log" || ! grep -q '^play: PASS ' "$log"; then
    tail -n 60 "$log"
    echo "play failed (exit $status, full log: $log)"
    return 1
  fi
  grep '^play: PASS ' "$log"
)

# A short rules soak (bot-only games with invariants), a short soak of the shipped tribes alone,
# and proof that planted faults turn it red.
# The long soak has its own script: scripts/soak.sh 300.
step_soak() {
  local status
  SOAK_LOG="$LOG_DIR/soak-gate.log" "$ROOT/scripts/soak.sh" 10 | tail -n 4
  status=${PIPESTATUS[0]}
  [ "$status" -eq 0 ] || return "$status"
  # The shipped set alone (no test or neutral cards), whenever a tribe folder exists.
  if find "$ROOT/src/content" -mindepth 2 -maxdepth 2 -name tribe.json -not -path "*/shared/*" | grep -q .; then
    SOAK_LOG="$LOG_DIR/soak-shipped.log" "$ROOT/scripts/soak.sh" 5 test_cards=0 neutral=0 | tail -n 2
    status=${PIPESTATUS[0]}
    [ "$status" -eq 0 ] || return "$status"
  fi
  "$ROOT/scripts/soak_plant.sh"
}

# The film tool (tools/feel) films its demo at 60 fps and checks that every frame is there and
# that the demo's drag landed, in about fifteen seconds. Skipped (not passed) where xvfb-run,
# ffmpeg or ffprobe is missing locally. In CI a missing tool fails the gate.
step_feel() {
  local log="$LOG_DIR/feel.log" status=0
  timeout -k 10 180 tools/feel/check.sh "$LOG_DIR/feel" >"$log" 2>&1 || status=$?
  if [ "$status" -eq 77 ]; then
    tail -n 1 "$log"
    return 77
  fi
  if [ "$status" -ne 0 ]; then
    cat "$log"
    return 1
  fi
  tail -n 1 "$log"
  # A property assertion cannot catch a shader that ignores opacity. Read rendered halo pixels.
  local pixel_log="$LOG_DIR/dupes-pixels.log" pixel_out="$LOG_DIR/dupes-pixels"
  timeout -k 10 90 xvfb-run -a -s "-screen 0 1920x1080x24 -nolisten tcp" \
    "$GODOT" --path "$ROOT" --rendering-driver opengl3 --audio-driver Dummy \
    --windowed --resolution 1920x1080 res://tests/screens/dupes_pixels.tscn \
    -- "--out=$pixel_out" >"$pixel_log" 2>&1 || status=$?
  # Xvfb cannot set a swap interval (the look/film tools encounter this same engine warning).
  # Exempt only this exact line in this rendered step; other warnings still fail the gate.
  local pixel_problems
  pixel_problems="$(problems "$pixel_log" | grep -vFx \
    "WARNING: Could not set V-Sync mode, as changing V-Sync mode is not supported by the graphics driver.")"
  if [ "$status" -ne 0 ] || [ -n "$pixel_problems" ]; then
    cat "$pixel_log"
    return 1
  fi
  grep '^dupes_pixels: PASS' "$pixel_log" || return 1
  # The L1 lights must fade and darken with their card's modulate (a dying card in a fight).
  pixel_log="$LOG_DIR/light-fade-pixels.log" pixel_out="$LOG_DIR/light-fade-pixels"
  timeout -k 10 90 xvfb-run -a -s "-screen 0 1920x1080x24 -nolisten tcp" \
    "$GODOT" --path "$ROOT" --rendering-driver opengl3 --audio-driver Dummy \
    --windowed --resolution 1920x1080 res://tests/screens/light_fade_pixels.tscn \
    -- "--out=$pixel_out" >"$pixel_log" 2>&1 || status=$?
  pixel_problems="$(problems "$pixel_log" | grep -vFx \
    "WARNING: Could not set V-Sync mode, as changing V-Sync mode is not supported by the graphics driver.")"
  if [ "$status" -ne 0 ] || [ -n "$pixel_problems" ]; then
    cat "$pixel_log"
    return 1
  fi
  grep '^light_fade_pixels: PASS' "$pixel_log"
}

# Exact replay must match every turn and must catch one deliberately changed action.
step_records() {
  "$ROOT/scripts/records.sh" games=2 first_seed=1001 plant=1
}

run_step "leftovers" step_leftovers
run_step "tools" step_tools
run_step "versions" step_versions
run_step "shell" step_shell
run_step "python" step_python
run_group format lint import
run_step "rules" step_rules
run_step "compile" step_compile
run_step "tests" step_tests
if [ "$CI_SCOPE" = ui ]; then
  echo "SKIP soak (presentation checks). Run ./scripts/check.sh for the full gate."
  run_group play feel records
else
  run_group play feel soak records
fi
summary
[ "${#FAILED[@]}" -eq 0 ]
