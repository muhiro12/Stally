#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../lib/task_utils.sh"

usage() {
  echo "Usage: bash ci_scripts/tasks/check_environment.sh --profile <swiftlint|rules|tests>" >&2
  exit 2
}

[[ $# -eq 2 && $1 == --profile ]] || usage
profile=$2
case "$profile" in
  swiftlint|rules|tests) ;;
  *) usage ;;
esac
ci_task_enter_repository "${BASH_SOURCE[0]}"

status=0
report_failure() {
  echo "$1" >&2
  status=1
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || report_failure "Missing command: $1. $2"
}

check_swiftlint_project() {
  local file configuration
  local -a candidates=()
  for file in Stally.xcodeproj/project.pbxproj Stally.xcodeproj/*.xcproj; do
    if [[ -f "$file" ]]; then
      candidates+=("$file")
    fi
  done

  if [[ ${#candidates[@]} -ne 1 ]]; then
    report_failure "Expected one project.pbxproj or JSON .xcproj configuration in Stally.xcodeproj; found ${#candidates[@]}."
  elif ! configuration=$(plutil -p "${candidates[0]}" 2>/dev/null); then
    report_failure "Unreadable project configuration: ${candidates[0]}"
  elif [[ "$configuration" != *"https://github.com/SimplyDanny/SwiftLintPlugins"* ]]; then
    report_failure "Stally.xcodeproj is missing the SwiftLintPlugins package dependency."
  fi
}

require_command xcodebuild "Select an Xcode installation with its command-line tools."
if [[ "$profile" == tests ]]; then
  [[ -f StallyLibrary/Package.swift ]] || report_failure "Missing file: StallyLibrary/Package.swift"
else
  require_command plutil "Install the macOS tools for inspecting project configurations."
  check_swiftlint_project
  if [[ "$profile" == rules ]]; then
    require_command rg "Install ripgrep to run repository source checks."
  fi
fi

if [[ $status -ne 0 ]]; then
  echo "Environment check failed for profile '$profile'." >&2
  exit "$status"
fi
echo "Environment check passed for profile '$profile'."
