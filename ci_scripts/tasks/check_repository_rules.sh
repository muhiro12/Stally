#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../lib/task_utils.sh"
ci_task_start "$@"

bash ci_scripts/tasks/check_environment.sh --profile rules
CI_SKIP_ENV_CHECK=1 bash ci_scripts/tasks/lint_swift.sh
bash ci_scripts/tasks/check_stally_boundaries.sh

echo "Repository rules check passed."
