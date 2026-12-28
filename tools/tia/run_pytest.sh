#!/usr/bin/env bash
# Runs one pytest test of tests/dragonfly (a node id from the repository's root) in a process of its
# own, against the coverage build of dragonfly, and writes its coverage as LCOV: the C++ lines every
# dragonfly server it started ran (gcov, written as each server exits), plus the Python lines of the
# test harness (coverage.py).
#   run_pytest.sh <tests/dragonfly/foo_test.py::test_x[case]> <lcov out>
set -u
id=$1 out=$2
root=$(cd "$(dirname "$0")/../.." && pwd)
build=${TIA_BUILD:-$root/build}
work=${TIA_WORK:-${RUNNER_TEMP:-/tmp}/tia}
mkdir -p "$work/failed"
prof=$(mktemp -d "$work/p.XXXXXX")
safe=$(printf '%s' "$id" | tr -c 'A-Za-z0-9_.-' '_' | cut -c1-200)
cd "$root/tests" || exit 1
# tests that download older dragonfly releases need the network: no namespace of their own
netns=on
case $id in tests/dragonfly/replication_config_test.py::*) netns=off ;; esac
# A test the markers deselect (exit 5) never ran: that's not a pass.
GCOV_PREFIX="$prof/gcov" DRAGONFLY_PATH="$build/dragonfly" COVERAGE_FILE="$prof/.coverage" \
  TIA_NETNS=${TIA_NETNS:-$netns} timeout 1100 "$root/tools/tia/netns.sh" python3 -m coverage run --source="$root/tests/dragonfly" -m pytest \
  -p no:cacheprovider --timeout=300 --color=no -m "${TIA_PYTEST_MARK:-not large}" "${id#tests/}" \
  --log-cli-level=WARNING > "$prof/pytest.log" 2>&1
rc=$?
tail -3 "$prof/pytest.log" >&2
[ $rc -eq 0 ] || { cp "$prof/pytest.log" "$work/failed/$safe.log"; }
if ! lerr=$("$root/tools/tia/lcov_from.sh" "$prof/gcov" "$prof/cpp.info" 2>&1); then
  printf 'coverage extraction failed:\n%s\n' "$lerr" >> "$work/failed/$safe.log"; [ $rc -ne 0 ] || rc=1
fi
cp "$prof/cpp.info" "$out"
if [ -f "$prof/.coverage" ] && (cd "$root" && COVERAGE_FILE="$prof/.coverage" python3 -m coverage lcov -q -o "$prof/py.info" >/dev/null 2>&1); then
  cat "$prof/py.info" >> "$out"
fi
rm -rf "$prof"
exit $rc
