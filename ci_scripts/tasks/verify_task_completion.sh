#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../lib/task_utils.sh"
ci_task_start "$@"

bash ci_scripts/tasks/check_repository_rules.sh
bash ci_scripts/tasks/test_stally_library.sh
git diff --check
git diff --cached --check

echo "Task completion verification passed."
