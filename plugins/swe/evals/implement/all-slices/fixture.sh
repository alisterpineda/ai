#!/usr/bin/env bash
# Same repository and plan as the resume-slice case: slice 1 is done, and
# slices 2 and 3 are left for --all to build.
exec bash "$(dirname "$0")/../resume-slice/fixture.sh"
