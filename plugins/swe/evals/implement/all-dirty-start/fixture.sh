#!/usr/bin/env bash
# The resume-slice repository with an uncommitted edit to a tracked file, which
# must stop --all before it starts a slice.
bash "$(dirname "$0")/../resume-slice/fixture.sh"
echo "A note not committed yet." >> README.md
