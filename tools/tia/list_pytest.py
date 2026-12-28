#!/usr/bin/env python3
"""Prints one test id per line: every pytest test of tests/dragonfly (repository-relative node id),
the markers CI selects ($TIA_PYTEST_MARK, default "not large"). Sharded by $TIA_SHARD/$TIA_SHARDS."""
import os, subprocess, sys, zlib
root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
mark = os.environ.get("TIA_PYTEST_MARK", "not large")
r = subprocess.run([sys.executable, "-m", "pytest", "--collect-only", "-q", "--color=no", "-p", "no:cacheprovider",
                    "-m", mark, "dragonfly"], cwd=os.path.join(root, "tests"), capture_output=True, text=True)
ids = [l.strip() for l in r.stdout.splitlines() if l.startswith("dragonfly/") and "::" in l]
if r.returncode != 0 or not ids:
    sys.exit(f"pytest --collect-only failed ({r.returncode}):\n{r.stdout[-3000:]}\n{r.stderr[-3000:]}")
shard, shards = int(os.environ.get("TIA_SHARD", 0)), int(os.environ.get("TIA_SHARDS", 1))
for i in ids:
    tid = "tests/" + i
    if zlib.crc32(tid.split("[")[0].encode()) % shards == shard:
        print(tid)
