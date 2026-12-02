#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../lib/task_utils.sh"
ci_task_start "$@"

status=0
check_app_sources() {
  local pattern=$1 message=$2 matches
  if matches=$(rg --line-number -g '*.swift' -- "$pattern" Stally/Sources); then
    printf '%s\n%s\n' "$message" "$matches" >&2
    status=1
  elif [[ $? -ne 1 ]]; then
    echo "Repository search incomplete: could not search Stally/Sources." >&2
    exit 2
  fi
}

check_app_sources '@Model' 'SwiftData model declarations belong in StallyLibrary.'
check_app_sources '\bItem\(' 'App views should create items through ItemOperations.'
if [[ $status -ne 0 ]]; then
  exit "$status"
fi
echo "Stally boundary check passed."
