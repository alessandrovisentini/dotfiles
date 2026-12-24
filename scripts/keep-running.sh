#!/usr/bin/env bash

# Keep the machine alive with the lid closed. Accepts a given duration like 3h
exec systemd-inhibit --what=handle-lid-switch --who=keep-running \
  --why="lid closed, keep running" sleep "${1:-infinity}"
