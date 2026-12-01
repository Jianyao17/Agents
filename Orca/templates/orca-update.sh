#!/usr/bin/env bash
set -euo pipefail
exec "@@BIN_DIR@@/orca-server" update "$@"
