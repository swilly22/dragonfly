#!/usr/bin/env python3
"""Prints one test id per line: the source file of each `ctest -L DFLY` test binary.
helio_cxx_test(<path> ...) in <dir>/CMakeLists.txt builds <dir>/<path>.cc into a test named
basename(<path>). Sharded by $TIA_SHARD/$TIA_SHARDS (on the id's hash)."""
import os, re, subprocess, sys, zlib
root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
build = os.environ.get("TIA_BUILD", os.path.join(root, "build"))
out = subprocess.run(["ctest", "-N", "-L", "DFLY"], cwd=build, capture_output=True, text=True, check=True).stdout
names = set(re.findall(r"Test\s+#\d+:\s+(\S+)", out))
src = {}
for d, _, files in os.walk(os.path.join(root, "src")):
    if "CMakeLists.txt" in files:
        text = open(os.path.join(d, "CMakeLists.txt")).read()
        for p in re.findall(r"helio_cxx_test\(\s*([A-Za-z0-9_/]+)", text):
            f = os.path.relpath(os.path.join(d, p + ".cc"), root)
            if os.path.exists(os.path.join(root, f)):
                src.setdefault(os.path.basename(p), f)
missing = sorted(n for n in names if n not in src)
if missing:
    sys.exit(f"no source file for ctest tests: {missing}")
shard, shards = int(os.environ.get("TIA_SHARD", 0)), int(os.environ.get("TIA_SHARDS", 1))
for n in sorted(names):
    if zlib.crc32(src[n].encode()) % shards == shard:
        print(src[n])
