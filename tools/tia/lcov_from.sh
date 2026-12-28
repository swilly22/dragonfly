#!/usr/bin/env bash
# Turns one test run's gcov data into LCOV.
#   lcov_from.sh <prefix dir> <lcov out>
# The run wrote its .gcda files under <prefix dir> (GCOV_PREFIX), at their objects' absolute paths.
# Only the objects of src/ count (helio is a submodule, third-party code isn't ours); their .gcno
# files, from the build, are copied beside them and lcov reads the pair. No data -> an empty LCOV
# ("ran, covered nothing"). lcov failing -> exit 1, so the test is recorded as failed, never as
# covering nothing.
set -u
d=$1 out=$2
root=$(cd "$(dirname "$0")/../.." && pwd)
build=${TIA_BUILD:-$root/build}
found=0
if [ -d "$d$build/src" ]; then
  while IFS= read -r f; do
    g=${f#"$d"}; g=${g%.gcda}.gcno
    [ -f "$g" ] && cp "$g" "${f%.gcda}.gcno" && found=1
  done < <(find "$d$build/src" -name '*.gcda')
fi
if [ $found = 0 ]; then printf 'TN:\n' > "$out"; exit 0; fi
t=$(mktemp -d "$d/lcov.XXXXXX")
if TMPDIR=$t lcov -q --capture --directory "$d$build/src" --output-file "$t/out.info" \
     --include "$root/src/*" ${TIA_LCOV_ARGS:-} \
     --ignore-errors mismatch,mismatch,negative,unused,source,gcov,inconsistent,empty > "$t/lcov.log" 2>&1; then
  cp "$t/out.info" "$out"
else
  grep -E 'ERROR|error' "$t/lcov.log" | tail -5 >&2; tail -3 "$t/lcov.log" >&2; printf 'TN:\n' > "$out"; exit 1
fi
