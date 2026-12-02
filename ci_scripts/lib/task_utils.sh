#!/usr/bin/env bash

ci_task_enter_repository() {
  local script=$1
  cd "$(dirname "$script")/../.."
  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "This script must run inside a git repository." >&2
    exit 1
  fi
}

ci_task_start() {
  if [[ $# -ne 0 ]]; then
    echo "This script does not accept arguments." >&2
    exit 2
  fi
  ci_task_enter_repository "${BASH_SOURCE[1]}"
}

ci_task_should_skip_environment_check() {
  [[ "${CI_SKIP_ENV_CHECK:-0}" == "1" || "${CI_SKIP_ENV_CHECK:-}" == "true" ]]
}
