#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../lib/task_utils.sh"
ci_task_start "$@"

if ! ci_task_should_skip_environment_check; then
  bash ci_scripts/tasks/check_environment.sh --profile tests
fi

destination=${CI_IOS_SIMULATOR_DESTINATION:-"platform=iOS Simulator,name=iPhone 17 Pro"}

cd StallyLibrary
xcodebuild \
  -scheme StallyLibrary \
  -destination "$destination" \
  test
