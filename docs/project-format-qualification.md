# Xcode Project Format Qualification

Stally uses `Stally.xcodeproj/project.xcproj`. The conversion for
[issue #23](https://github.com/muhiro12/Stally/issues/23) changed the project
representation while preserving the app's effective build settings.
[Apple's conversion guide][conversion] describes conversion in Xcode 27.2 and
reader support from Xcode 27.0.

## Conversion evidence

On October 18, 2026, Xcode 27.2 beta (`27B5038j`) converted a disposable copy
and the tracked project to identical JSON. Commit `12c180a` isolates the
conversion, `304eda1` restored the original project, and `fc923f3` reapplied
the same output. The round trip preserved the following:

- The 38-object property-list graph after resolving regenerated identifiers,
  including target membership and exclusions, scheme targets, products,
  package requirements, entitlements and deployment settings.
- The order of executable build phases and linked frameworks.
- All 571 evaluated app settings and 572 settings for the UI-test target that
  existed at that revision, compared on the same destination.

Xcode 27.1 (`27A9275`) discovered the targets, configurations and schemes.
The build and library tests ran on 27.2. On October 20, Xcode 27.2 RC
(`27B48`) round-tripped commit `6ddd96c` to byte-identical JSON, built the
app and passed the 193 library tests then present on iOS Simulator 27.2
(`24B114`). The [full trial record][trial] preserves the comparison,
diagnostics and historical verification-tool changes.

## Reversing the conversion

Start from a disposable copy of the **current** project so later target,
package and signing changes survive. The tested commands convert to the
property-list format and back to JSON, respectively:

```sh
xcodebuild -project Stally.xcodeproj -convert-project 'Xcode 27.0'
xcodebuild -project Stally.xcodeproj -convert-project 'Xcode Project'
```

Compare effective settings on the same toolchain and destination. Check schemes,
target membership, package pins, signing settings and the order of build phases
and framework inputs before applying the replacement. Keep one authoritative
configuration in the project bundle. For tools requiring strict JSON, normalize
Xcode's output with `plutil -convert json -o -` before parsing trailing commas.
Run the [current build and test checks](../README.md#build-and-test) on the
replacement.

[conversion]: https://developer.apple.com/documentation/xcode/updating-your-xcode-project-configuration-file-format
[trial]: https://github.com/muhiro12/Stally/blob/af16dd22876e50f0b4a49bda5c2d525e92ea5c72/docs/project-format-qualification.md
