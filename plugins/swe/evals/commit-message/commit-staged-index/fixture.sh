#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../shop.sh"
# The user's own staged change, which the commit must take as it is, next to
# an unstaged local tweak it must leave out. The change is a typo fix, which
# needs no body.
sed -i.bak 's/recieve/receive/' README.md && rm README.md.bak
git add README.md
sed -i.bak 's|https://api.example.com|http://localhost:8000|' config/settings.py && rm config/settings.py.bak
