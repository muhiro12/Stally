# Stally

Stally is a pre-release app for iPhone, iPad and Mac for keeping a quiet record of the
things and places that matter to you. Record everyday choices with Marks,
look back on time together, or keep both kinds of knowledge for the same Item.

## Branches and release review

Use `develop` for daily development. Keep agent review and the documented
verification checks in the daily workflow. Before pushing, review the outgoing
commits and the results of the applicable [build and test checks](#build-and-test).
`main` tracks the released baseline.
Before shipping, review `main...develop` and record the exact candidate commit.
After publication, merge that released commit into `main`; do not include later
work added to `develop`. Preserve commit ancestry so the next release comparison
starts from the previous released candidate.

There is no released baseline before the first release. Until then, `main` is
only a provisional snapshot, and the first release requires review of the full
candidate rather than only the difference from that snapshot.

## Development

This local integration uses a sibling `../MHPlatform` checkout with the
`MHHouseAds` product. Switch the app project and StallyLibrary back to a
published package and refresh both resolutions before distribution.

Start with the [first-release contracts](docs/first-release-contract-summary.md).
Use the [product behavior](docs/product-behavior-design.md) to derive Operations
and the app and system interfaces that call them.
Apply the [data portability policy](docs/data-portability-policy.md) when deciding
export/import scope, user explanations, or historical compatibility costs.

| Work | Entry point |
| --- | --- |
| Persistence and record ownership | [Five-model schema](docs/model-schema-design.md), [native sync](docs/sync-lifecycle-design.md) |
| Live app reads and model propagation | [SwiftData app data flow](docs/swiftdata-app-data-flow.md) |
| Editing, photos and time together | [Item editing](docs/item-context-implementation.md), [photo storage](docs/photo-storage-design.md), [period readings](docs/period-readings-design.md) |
| Optional text input assistance | [On-device extraction and draft review](docs/item-input-assistance.md) |
| Import, export and conflicts | [File format](docs/export-file-format-design.md), [identity and review](docs/import-identity-design.md) |
| Published interfaces | [Identifiers](docs/saved-key-and-identifier-design.md), [App Intent inventory](docs/app-intents-publication-review.md) |
| App navigation and controls | [Library interface](docs/library-interface-implementation.md) |
| Release qualification | [Repository review](docs/first-release-review.md), [distribution readiness](docs/release-readiness.md) |
| Local development | [DEBUG store and samples](docs/fixture-architecture.md), [diagnostics](docs/diagnostics-access.md), [update policy](docs/remote-update.md) |

`Stally/` contains the SwiftUI app and App Intent adapters. `StallyLibrary/`
owns the SwiftData schema and shared Operations. MHPlatform supplies
strict HTTPS routing, guarded writes, announcement retention, and verified
file-package staging. StallyLibrary owns the transfer format, image validation,
and atomic export writes. MHUI 2.7.0 supplies shared List and Form presentation,
including the optional [Simple Appearance](docs/library-interface-implementation.md#mhui-presentation-ownership)
mode. The app composes MHAppRuntime,
MHAppRuntimeDefaults, MHAppRuntimeLicenses and MHHouseAds. The free version
can show one bundled promotion at the end of Library. No network ad SDK is linked.

Debug and Release each use SwiftData's default store and shared preferences
in [separate App Groups](docs/saved-key-and-identifier-design.md). Provision
`com.muhiro12.Stally.Debug` with `group.com.muhiro12.Stally.Debug` for development.
Debug stays local on every platform. Only Release uses the production identity,
StoreKit and optional private CloudKit mirroring. The app selects mirroring
at launch from the subscription state and sync preference. A failed open
surfaces the error. Incompatible prerelease test installations can be
reinstalled. The first-release schema and portable format define the
compatibility baseline for future published versions.

## Mac and local MCP

Choose the Stally scheme and My Mac. The native Mac app includes
[optional local MCP access](docs/local-mcp.md) to the open library.
Debug and Release have separate app identities, stores, client registrations
and approvals. Run the [isolated check](docs/local-mcp.md#isolated-check)
when changing MCP. Build both Mac and iOS to verify platform boundaries.

## Build and Test

Development uses Xcode 27.2. The project uses the JSON `project.xcproj`
configuration, and all declared app/library deployment targets are 27.2. See the
[conversion and qualification record](docs/project-format-qualification.md)
for the toolchain comparison and how to reverse the conversion after subsequent
project edits.

Use the Xcode-native integration available in the environment for app build,
run, runtime-log, Preview, live UI, and screenshot evidence. Resolve current
actions from its runtime inventory.

Before changing Xcode selection, record the original scheme and destination,
switch only to discovered values, and end sessions or runs started solely for
verification. Restore the original scheme first, rediscover its destinations,
restore the original destination, and confirm the selection. Report failed
restoration.

Choose the smallest evidence set proving the changed boundary:

- Shared-library logic, models, resources, or tests: run
  `bash ci_scripts/tasks/test_stally_library.sh`. Set
  `CI_IOS_SIMULATOR_DESTINATION` to a discovered iOS 27.2 Simulator rather than
  relying on the script's default device name.
- Public APIs, `*Operations`, persistence, wire, or adapter contracts: also
  build `Stally.xcodeproj`, scheme `Stally`, on a discovered iOS 27.2 Simulator.
- Swift or Xcode project changes: build the `Stally` app scheme.
- App Intents: confirm app-build metadata extraction and catalog-backed intent
  strings, and test the underlying library behavior with unit tests. These
  checks do not prove out-of-process intent execution, spoken Siri, or
  locked-device behavior; obtain separate manual evidence when needed.
- Runtime persistence, CloudKit, or monetization wiring: run the app and review
  relevant SwiftData, CloudKit, ModelContainer, App Intents, StoreKit, Google
  Mobile Ads, fatal, crash, and exception logs.
- Inspect static layout changes in a targeted Preview or screenshot. For
  changes to controls, displayed counts, navigation, or state propagation,
  including changes through a dependency, exercise the affected flow in the
  running app. Verify when the result appears and what survives the change.
  For shared list and form presentation, use the
  [Simple Appearance check](docs/library-interface-implementation.md#verification-boundary).
  Include the observed results in review before pushing.
- Use the library's disk-store tests for Mark and Period edits, sample
  insertion refusal, and persistence after reopen. Revisit the live flow
  when the app startup path changes. Do not introduce an automated UI test
  runner.
- Localization: audit catalogs for `en,es,fr,ja,zh-Hans`, confirm app and library
  resource processing, and capture affected surfaces in the changed languages. When the
  `string-catalog-maintainer` skill is available, resolve its audit script from
  the loaded skill package and pass `--project-root .`,
  `--required-locales en,es,fr,ja,zh-Hans`, and `--format markdown`.

After Swift edits, run the explicit formatter. Run retained rules when the
changed boundary affects their checks:

```sh
bash ci_scripts/tasks/format_swift.sh
bash ci_scripts/tasks/check_repository_rules.sh
```

The rules entry point runs strict SwiftLint and checks app sources for SwiftData
model declarations and direct Item construction.
SwiftLint comes from the project-declared `SwiftLintPlugins` dependency.
Follow the repository SwiftLint configuration and existing Swift source style.
Markdown follows the [markdownlint rules](https://github.com/DavidAnson/markdownlint/blob/main/doc/Rules.md).

`bash ci_scripts/tasks/verify_task_completion.sh` is a compatibility aggregate
of retained rules, library tests, and whitespace checks. It does not replace
app build or runtime evidence. `StallyLibrary` package builds are available
through the native package scheme; the library-test script drives package tests.
Xcode Cloud owns formal CI builds, tests, and archives.

Release UI smoke auditing remains a separate, non-destructive pass. Do not
erase Simulator data, reset containers, or add test targets solely for an audit
unless explicitly requested. Keep UI review reports separate from preserved
product-intent documents.

## Support and Privacy

- [Support](https://muhiro12.github.io/Stally/)
- [Privacy Policy](https://muhiro12.github.io/Stally/privacy.html)
