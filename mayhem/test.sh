#!/usr/bin/env bash
#
# mayhem/test.sh — RUN this repo's OWN functional test suite (already built by mayhem/build.sh).
# exit 0 = pass. EDIT per repo. PATCH-grade oracle: after an agent patches the source, the grader
# rebuilds (build.sh) then runs this. DELETE this file if the repo has no meaningful tests.
#
# IMPORTANT:
#  * Must assert BEHAVIOR/OUTPUT, not just exit status. The oracle has to check asserted values /
#    golden-output diffs / known-answer results — so a PATCH that "fixes" a bug by making the program
#    exit(0) (or any no-op) FAILS here. Running inputs and checking only "exit 0 / didn't crash" is
#    NOT a functional test (it's trivially reward-hackable) — use the project's real assertion suite.
#  * Do NOT build here — mayhem/build.sh already compiled the test suite (with the project's normal
#    flags). This script only RUNS the pre-built tests and reports counts. If the test runner is
#    missing, that's a build.sh bug — fail loudly rather than silently rebuilding.
#  * REQUIRED OUTPUT — a CTRF (https://ctrf.io) summary so Mayhem/the PATCH grader reads the counts:
#      - writes a CTRF JSON report to ${CTRF_REPORT:-$SRC/ctrf-report.json}, and
#      - prints a one-line `CTRF {...}` marker to stdout (same JSON, compact).
#    Only `results.summary` (with tests/passed/failed/pending/skipped/other) is required.
#    Use the emit_ctrf helper below; it computes tests = passed+failed+skipped and sets the exit
#    code (0 iff failed==0). Map your framework's output to passed/failed/skipped.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${MAYHEM_JOBS:=$(nproc)}"   # build parallelism; env-overridable, falls back to nproc (use -j"$MAYHEM_JOBS")
cd "$SRC"

# emit_ctrf <tool> <passed> <failed> [skipped] [pending] [other]
# Writes a CTRF report (file + stdout `CTRF {...}` marker) and returns non-zero iff failed>0.
emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

# Run the pre-built upstream test binaries (build.sh: go test -c, normal flags) from each package dir.
T="$SRC/mayhem/build/tests"
passed=0; failed=0; skipped=0
for pkg in dhcpv4 dhcpv6 rfc1035label dhcpv4/ztpv4 dhcpv6/ztpv6; do
  bin="$T/$(echo "$pkg" | tr / _).test"
  [ -x "$bin" ] || { echo "test.sh: missing $bin (build.sh bug)" >&2; failed=$((failed+1)); continue; }
  out=$(cd "$SRC/$pkg" && "$bin" -test.v 2>&1); rc=$?
  p=$(printf '%s\n' "$out" | grep -cE '^\s*--- PASS' || true)
  f=$(printf '%s\n' "$out" | grep -cE '^\s*--- FAIL' || true)
  s=$(printf '%s\n' "$out" | grep -cE '^\s*--- SKIP' || true)
  echo "$pkg: pass=$p fail=$f skip=$s rc=$rc"
  [ "$rc" -eq 0 ] || { [ "$f" -gt 0 ] || f=1; printf '%s\n' "$out" | tail -20; }
  passed=$((passed+p)); failed=$((failed+f)); skipped=$((skipped+s))
done
# A no-op build (no assertions executed) must not pass.
[ "$passed" -gt 0 ] || failed=$((failed+1))
emit_ctrf "go-test" "$passed" "$failed" "$skipped"
