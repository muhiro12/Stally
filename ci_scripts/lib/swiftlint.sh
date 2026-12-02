#!/usr/bin/env bash

ci_swiftlint_find_binary() {
  local root candidate
  for root in "$@"; do
    [[ -d "$root/artifacts" ]] || continue
    candidate=$(find "$root/artifacts" -type f -path '*/SwiftLintBinary.artifactbundle/macos/swiftlint' \
      -print | LC_ALL=C sort | sed -n '1p') || return 1
    if [[ -n "$candidate" && -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

ci_swiftlint_resolve_binary() {
  local repository_root=$1
  local shared_directory=${CI_SHARED_DIR:-$repository_root/.build/ci/shared}
  local cache_directory=${CI_CACHE_DIR:-${AI_RUN_CACHE_ROOT:-$shared_directory/cache}}
  local packages=${CI_SWIFT_PACKAGE_DIR:-$cache_directory/source_packages}
  local derived_data=${CI_DERIVED_DATA_DIR:-$shared_directory/DerivedData}
  local resolver_home=$shared_directory/home

  if [[ -n "${CI_SWIFTLINT_BIN:-}" && -x "$CI_SWIFTLINT_BIN" ]]; then
    printf '%s\n' "$CI_SWIFTLINT_BIN"
    return 0
  fi
  if ci_swiftlint_find_binary "$packages" "$derived_data/SourcePackages"; then
    return 0
  fi

  mkdir -p "$packages" "$cache_directory/package" "$cache_directory/swiftpm/"{cache,config} \
    "$shared_directory/tmp" "$resolver_home/Library/"{Caches,Developer,Logs} || return
  echo "Resolving project-managed SwiftLint binary..." >&2
  env HOME="$resolver_home" TMPDIR="$shared_directory/tmp" XDG_CACHE_HOME="$cache_directory" \
    SWIFTPM_CACHE_PATH="$cache_directory/swiftpm/cache" SWIFTPM_CONFIG_PATH="$cache_directory/swiftpm/config" \
    xcodebuild -resolvePackageDependencies -project "$repository_root/Stally.xcodeproj" \
      -clonedSourcePackagesDirPath "$packages" -packageCachePath "$cache_directory/package" \
      -skipPackagePluginValidation >&2 || return

  ci_swiftlint_find_binary "$packages" "$derived_data/SourcePackages" || {
    echo "Could not locate the project-managed SwiftLint binary after resolving package dependencies." >&2
    return 1
  }
}

ci_swiftlint_run() (
  local mode=$1
  local file_list file swiftlint_binary
  local -a flags swift_files=()

  case "$mode" in
    format) flags=(--fix --format) ;;
    lint) flags=(--strict) ;;
    *) echo "Unknown SwiftLint mode: $mode" >&2; return 2 ;;
  esac

  if ! ci_task_should_skip_environment_check; then
    bash ci_scripts/tasks/check_environment.sh --profile swiftlint
  fi

  file_list=$(mktemp "${TMPDIR:-/tmp}/stally-swift-files.XXXXXX")
  trap 'rm -f "$file_list"' EXIT
  git ls-files --cached --others --exclude-standard -z -- '*.swift' > "$file_list"
  while IFS= read -r -d '' file; do
    if [[ -f "$file" ]]; then
      swift_files+=("$file")
    fi
  done < "$file_list"
  if [[ ${#swift_files[@]} -eq 0 ]]; then
    echo "No Swift files found to $mode."
    return 0
  fi

  swiftlint_binary=$(ci_swiftlint_resolve_binary "$PWD")
  "$swiftlint_binary" lint --quiet --no-cache "${flags[@]}" "${swift_files[@]}"
  echo "SwiftLint ($mode) passed."
)
