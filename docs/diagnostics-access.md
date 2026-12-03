# Debug Screen Access

## Entry and Availability

Open **Settings > Advanced > Debug** from the Library sidebar in any build.
Back returns through Advanced to Settings, preserving the Library selection.
If the store fails to open, the startup-error screen offers Debug in its own
sheet. Both entries use the `ladybug` symbol and the same localized name.

[Issue #34](https://github.com/muhiro12/Stally/issues/34#issuecomment-6465665557)
records the decision to make inspection discoverable. The entry requires no
unlock gesture, account role or saved preference. Include its location and
read-only purpose in App Review notes.

## Read and Write Boundary

All builds show the open container's disk or in-memory configuration, configured
CloudKit status, record counts, app version/build and schema version. Counts
include archived Items and records outside the current Library filter.
**Refresh Information** performs local reads through
[DiagnosticsOperations](../StallyLibrary/Sources/Diagnostics/DiagnosticsOperations.swift).
It preserves pending edits and does not load image payloads. Startup and read
errors stay visible. Configured CloudKit status does not establish convergence.

Release exposes no mutation, reset, upload, log export or full store path.
DEBUG adds store-location details, [next-launch store controls](fixture-architecture.md#developer-controls)
and [manual sample insertion](fixture-architecture.md#manual-sample-insertion).
The Operations layer verifies eligibility before writing.

## Verification

On November 12, 2026, English and Japanese Debug runs on an iPhone 18 Pro
Simulator (iOS 27.2) exercised the Settings route, both Back steps and refresh.
The nonempty development store kept sample insertion disabled. Japanese Release
exposed the same read-only route and counts. The development controls and full
paths were absent from the screen, and development types were absent from the
Release executable.

The startup-error route, dark appearance, Dynamic Type, VoiceOver and installed
distribution builds were outside those runs. The [earlier verification record][history]
includes the manual insertion and Release inspections. See the
[release checklist](release-readiness.md#remaining-release-checks) for device checks.

[history]: https://github.com/muhiro12/Stally/blob/74d6a75bf1d39361e241dd11474e44560f4076a5/docs/diagnostics-access.md
