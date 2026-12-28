#!/usr/bin/env bash
# Runs one C++ test binary (ctest -L DFLY) against the coverage build, in the modes CI runs it, and
# writes its coverage as LCOV.
#   run_gtest.sh <src/.../foo_test.cc> <lcov out>
# Exits non-zero if any mode fails.
set -u
id=$1 out=$2
root=$(cd "$(dirname "$0")/../.." && pwd)
build=${TIA_BUILD:-$root/build}
name=$(basename "$id" .cc)
work=${TIA_WORK:-${RUNNER_TEMP:-/tmp}/tia}
mkdir -p "$work/failed"
prof=$(mktemp -d "$work/g.XXXXXX")
log=$prof/test.log
rc=0
mode() {  # <label> <env...> -- <extra args>
  local label=$1; shift
  echo "=== $label" >> "$log"
  env GCOV_PREFIX="$prof/gcov" FLAGS_fiber_safety_margin=4096 "$@" \
    "$root/tools/tia/netns.sh" ctest --test-dir "$build" -R "^${name}\$" --output-on-failure --timeout 900 >> "$log" 2>&1 \
    || { echo "FAILED: $label" >> "$log"; rc=1; }
}
mode iouring
mode epoll FLAGS_force_epoll=true
mode cluster FLAGS_cluster_mode=emulated
mode cluster-hashtags FLAGS_cluster_mode=emulated FLAGS_lock_on_hashtags=true
# the extra runs CI makes of a few binaries, with a flag
extra() {
  echo "=== extra $*" >> "$log"
  (cd "$build" && GCOV_PREFIX="$prof/gcov" FLAGS_fiber_safety_margin=4096 timeout 900 \
     "$root/tools/tia/netns.sh" "./$name" "$@") >> "$log" 2>&1 || { echo "FAILED: extra $*" >> "$log"; rc=1; }
}
case $name in
  json_family_test) extra --jsonpathv2=false ;;
  search_test|search_family_test) extra --use_numeric_range_tree=false ;;
esac
grep -E "FAILED|tests passed|Failed" "$log" | tail -5 >&2
[ $rc -eq 0 ] || cp "$log" "$work/failed/$name.log"
if ! lerr=$("$root/tools/tia/lcov_from.sh" "$prof/gcov" "$out" 2>&1); then
  printf 'coverage extraction failed:\n%s\n' "$lerr" >> "$work/failed/$name.log"; rc=1
fi
rm -rf "$prof"
exit $rc
