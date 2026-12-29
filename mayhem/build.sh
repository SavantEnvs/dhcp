#!/usr/bin/env bash
#
# mayhem/build.sh — build this repo's go-fuzz harness(es) as sanitized libFuzzer
# binaries (OSS-Fuzz Go path: go-fuzz-build -libfuzzer + clang link). EDIT per repo.
#
# Runs inside the commit image (GO mayhem/Dockerfile) as `mayhem` in /mayhem.
# GOROOT/GOPATH/GOMODCACHE are pinned by the Dockerfile ENV (under /opt/toolchains —
# absolute, $HOME-independent).
#
# AIR-GAPPED CONTRACT (SPEC §6.5): the PATCH tier re-runs THIS script OFFLINE.
#   - This FIRST build (in CI, online) populates the module cache under $GOMODCACHE.
#   - The module cache doubles as a FILE PROXY at $GOMODCACHE/cache/download. We set
#     GOPROXY to that file proxy FIRST, network LAST: the offline re-run resolves
#     entirely from the cache, and the network fallback only fills cache-misses on
#     this first online build. -mod=mod lets go-fuzz-build's `go get` of go-fuzz-dep
#     update go.mod from the cache. (GOPROXY=off is NOT enough — it blocks reading
#     the version list from the cache, which `go get` needs.)
#   - For a FULLY self-contained tree instead: `go mod vendor` and build -mod=vendor.
set -euo pipefail

[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH

: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
# OSS-Fuzz Go path is ASan-only for the libFuzzer link (keep ASan regardless of base default).
: "${SANITIZER_FLAGS=-fsanitize=address}"
: "${MAYHEM_JOBS:=$(nproc)}"
export CC CXX LIB_FUZZING_ENGINE SANITIZER_FLAGS MAYHEM_JOBS
# DWARF < 4 (SPEC §6.2 item 10); the shim is the first CU.
: "${GO_DEBUG_FLAGS:=-g -gdwarf-3}"

# Resolve modules offline-first from the in-image cache; network only as a fallback.
# $(go env GOMODCACHE) reads the pinned ENV, so it is correct under ANY $HOME.
export GOFLAGS="${GOFLAGS:--mod=mod}"
export GOPROXY="${GOPROXY:-file://$(go env GOMODCACHE)/cache/download,https://proxy.golang.org,direct}"

cd "$SRC"
go version

# go-fuzz-build needs the go-fuzz-dep package on the module graph. With -mod=mod +
# the file-proxy GOPROXY this resolves from the cache offline (no-op if already present).
go get github.com/dvyukov/go-fuzz/go-fuzz-dep

mkdir -p "$SRC/mayhem/build"

# The pinned go-fuzz-build already emits LLVMFuzzerInitialize (waits for the Go runtime), so the
# template's go_runtime_ready.c shim would be a duplicate symbol and is not used. Leak detection off.
LSAN_O="$SRC/mayhem/build/lsan_off.o"
$CXX $SANITIZER_FLAGS $GO_DEBUG_FLAGS -c "$SRC/mayhem/lsan_off.cc" -o "$LSAN_O"

# <harness dir under mayhem/harnesses>:<target name> (target names are the Mayhem slugs)
TARGETS="dhcpv4:dhcp-dhcpv4-fuzz dhcpv6:dhcp-dhcpv6-fuzz label:dhcp-label-fuzz duid:dhcp-duid-fuzz \
optionv6:dhcp-optionv6-fuzz optionv4:dhcp-optionv4-fuzz ztpv4:dhcp-ztpv4-fuzz ztpv6:dhcp-ztpv6-fuzz relay:dhcp-relay-fuzz"

for pair in $TARGETS; do
  dir="${pair%%:*}"; TARGET="${pair##*:}"
  echo "=== building $TARGET (go-fuzz-build -libfuzzer) ==="
  (
    cd "$SRC/mayhem/harnesses/$dir"
    go-fuzz-build -libfuzzer -o "$SRC/mayhem/build/$TARGET.a"
  )
  # shellcheck disable=SC2086
  $CXX $SANITIZER_FLAGS $LIB_FUZZING_ENGINE $GO_DEBUG_FLAGS "$LSAN_O" \
      "$SRC/mayhem/build/$TARGET.a" -o "/mayhem/$TARGET"
  nm "/mayhem/$TARGET" | grep ' T LLVMFuzzerInitialize$' >/dev/null \
    || { echo "build.sh: LLVMFuzzerInitialize missing from /mayhem/$TARGET" >&2; exit 1; }
  echo "built /mayhem/$TARGET"
done

# Project test suite, NORMAL flags (no sanitizers; cgo on so the binaries are dynamically linked, which the sabotage check needs): pre-built test binaries that test.sh only RUNS.
TESTDIR="$SRC/mayhem/build/tests"
mkdir -p "$TESTDIR"
for pkg in dhcpv4 dhcpv6 rfc1035label dhcpv4/ztpv4 dhcpv6/ztpv6; do
  out="$TESTDIR/$(echo "$pkg" | tr / _).test"
  (cd "$SRC/$pkg" && CGO_ENABLED=1 go test -c -o "$out" .)
done

# (EDIT) Build the project's TEST suite too, with NORMAL flags (a clean build) so
# mayhem/test.sh only RUNS it. Go's own `go test` compiles on demand; if you want a
# pre-built runner, `go test -c` the relevant packages here and stash the binaries.
echo "build.sh complete"
