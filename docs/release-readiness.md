# First-release qualification

Use the [first-release contracts](first-release-contract-summary.md)
and the [App Intents inventory](app-intents-publication-review.md) for the release
candidate. [Issue #8](https://github.com/muhiro12/Stally/issues/8) tracks distribution
setup. Record the candidate, environment and result for each check.
The [repository review](first-release-review.md) records source fixes
and Simulator evidence separately from the distribution checks below.

Store text and the monthly offer are maintained in
[Store resources](../AppStore/README.md). The identifiers include the Store SKU.

Check the signed App Groups entitlement against the
[build-specific identifiers](saved-key-and-identifier-design.md).
Debug should have only the development group and no iCloud entitlement.
Verify the production group on Release and use only that app identity
for TestFlight and App Store Connect.

## Native Mac candidate

Use only the production Stally identity for distribution. Verify Mac
provisioning, sandbox entitlements, App Group storage, iCloud, purchases,
links and file panels on the signed Release candidate. Compare the
[local MCP catalog and access boundary](local-mcp.md) with the published
App Intents. Check connection, cancellation, approvals, locked sessions,
revocation and app restart with the distributed executable. Review privacy
text, client data sharing, licenses, Mac metadata and screenshots before
submission. The isolated development host cannot qualify distribution.

## Repository privacy declarations

The app's `PrivacyInfo.xcprivacy` declares the required-reason API uses in the
app and its statically linked StallyLibrary:

- UserDefaults: `CA92.1` for app-only preferences and `1C8F.1` for the App Group
  preferences used by the app and its system entry points.
- File attributes: `C617.1` for operation-owned staging files and `3B52.1` for
  user-selected import files. The transfer reader uses `fstat` to validate file
  type and size; it does not use timestamps to order records or identify people.
- Disk space: `E174.1` for rejecting transfer staging or import when capacity
  is insufficient. Available capacity is not transmitted.

These reasons follow [Apple's required-reason API inventory](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype).
Validate the packaged manifest in the release artifact as part of distribution
qualification. This declaration does not replace App Store privacy disclosures
or the privacy manifests owned by dependencies.

## Store configuration

App Store Connect read-back confirmed app ID `6760996986`, bundle ID and SKU
`com.muhiro12.Stally`. Active Apple-issued App Store provisioning profiles contain
`group.com.muhiro12.Stally` and `iCloud.com.muhiro12.Stally`, matching the source
entitlements and model-container configuration. This confirms registration and
profile alignment, not the signature of a future release archive or production
CloudKit synchronization.

The monthly product `com.muhiro12.Stally.subscriptions.monthly` is registered
with a one-month period. Its English and Japanese names and descriptions, and
the app's version 1.0 descriptions, were applied and read back exactly. A fresh
Apogee metadata plan reported both descriptions unchanged.

On December 1, App Store Connect accepted monthly price changes for 135
territories. A read-back matched all 175 intended prices. The US price is
USD 2.49 per month. Japan is JPY 200 per month, overriding Apple's JPY 400
equalization. The other 173 territories use Apple's equalizations from USD 2.49.
The previous availability check covered all 175 subscription territories. The app download
price is free in all 175 price territories. New subscription territories are
enabled automatically, matching the intended broad distribution policy.

Version 1.0 supports app promotions. Verify that the shared catalog is
published, valid and reachable from the Release build. Check both host
platforms and the no-catalog state. Before submission reconcile the
five local descriptions and subscription benefits with both storefronts
and verify the published privacy and support pages.

On December 2, App Store Connect returned the expected support URL, privacy
policy URL and search keywords for both English (US) and Japanese. Both
public pages returned HTTP 200. A fresh Apogee plan found no differences in
the version metadata supplied by the repository.

On December 10, App Store Connect returned the expected app name, English
privacy policy link, version description, keywords, support URL and monthly
subscription and group localizations for Spanish (Spain), French (France)
and Simplified Chinese. Apogee found no version metadata differences across
the five supported Store locales.

On December 10, App Store Connect showed Lifestyle as the primary category.
The age-rating questionnaire for the features in 1.0 produced a rating of 4+
in 172 territories, with local ratings in the other three. Revisit the
advertising answer for the app promotions before submission.

The unpublished App Privacy draft in App Store Connect anticipates AdMob.
It lists coarse location, device ID, product interaction, advertising data,
crash data, performance data and other diagnostic data. Device ID is marked
as linked to the user and used for tracking. App Privacy is app-wide. For the
1.0 submission, publish answers reflecting the actual data flows of app
promotions. Reassess the seven categories if AdMob is introduced.

App distribution is set to all current and future App Store territories.
All 175 current territories showed availability upon release. App Store
Connect also lists a security assessment and an AI-generated content
declaration for distribution in mainland China. These requirements remain
separate from territory selection.

The subscription remains `MISSING_METADATA`, with no review screenshot.
Store screenshots, remaining submission fields, purchase/restore tests and
production sync qualification remain release work.

## Distribution artifact checked on December 2

Xcode Cloud run 68 passed the iOS tests and archive for `5426363` and
exported the App Store IPA for Stally 1.0 (68).

- The exported app passed strict signature verification. Its signed
  entitlements selected the production CloudKit environment, the expected
  iCloud container and App Group, production push notifications and the
  associated domain. The debugger entitlement was disabled.
- The arm64 UUID of the exported executable matched the app dSYM in the
  same run's archive. The packaged privacy manifest matched the source
  declaration, including the required-reason API entries.
- The associated domain's origin and Apple's associated-domains CDN both
  returned the signed app's identifier and its `/Stally/item/*` rule.

These checks cover build 68. Store disclosures, the deployed CloudKit schema
and installed link handling have separate verification steps.

## Remaining release checks

- If the shipping build changes, compare its signature and entitlements with
  the intended [identifiers](saved-key-and-identifier-design.md) and check its dSYM.
- Verify the production schema and device-to-device synchronization, offline
  writes and account transitions with the intended environment.
- Open a shared HTTPS Item link from outside an installed app. Check locked-device
  authentication and replay of saved Shortcuts. Verify photo and file-provider
  access on devices with a representative workload.
- Qualify [text input assistance](item-input-assistance.md) on eligible hardware:
  Japanese/English prose, missing or ambiguous details, unsupported language,
  Intelligence disabled or preparing, cancellation/retry, and VoiceOver review.
  Manual editing must remain usable; suggestions must not silently save or
  replace existing draft text. Verify period date precision, acquisition
  alternatives, continuation review, correction/removal before Save, and conflict
  recovery without partial writes. Verify Prepare Item from Text through Shortcuts.
- Release 1.0 offers optional iCloud sync and hides app promotions for
  subscribers. Verify a single placement at the end of Library for free
  accounts, its report link and store actions. Check that purchase and
  restore hide the promotion without a relaunch or enabling iCloud. Verify subscription
  product metadata, price, purchase, restore, renewal, expiration and revocation;
  the app must explain that sync configuration changes apply on next launch.
  Qualify same-store enable/disable transitions and offline entitlement startup.
  Before adding network ads in a future release, obtain production identifiers,
  configure UMP consent, verify subscription-based ad removal, and reconcile the SDK manifests,
  AdMob settings, privacy policy and Store disclosures. If the configuration
  uses device IDs for cross-company tracking, require App Tracking Transparency
  authorization before tracking. Test the undetermined and denied states as well
  as the authorized path. Google's UMP consent to request ads is a separate signal.
- Verify the support and privacy destinations, App Store disclosures, dependency
  licenses and signed distribution artifact against the behavior being shipped.
  Review the paid-sync offer against the [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/).
  Stally support and privacy page sources live under `.github/pages/`.
- Exercise filter reset and return navigation, new and linked Item visibility,
  repeated Marks and Undo, and package versus JSON export. Check Files-to-Stally
  drops, multiple or unsupported files, outgoing text drops, pointer interaction,
  Dynamic Type and VoiceOver. Exercise cancellation during photo loading and
  external URL handoff. Use physical photo providers and HDR inputs to check
  rendering, memory use and scrolling.
