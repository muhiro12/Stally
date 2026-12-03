#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../lib/task_utils.sh"
ci_task_start "$@"
source ci_scripts/lib/swiftlint.sh
ci_swiftlint_run format
