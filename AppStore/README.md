# Store resources

The first-release offer is free use on one device with optional paid
iCloud synchronization and removal of app promotions. The subscription does not add
iCloud storage capacity. Enabling or disabling synchronization takes effect on
the next launch, and ending a subscription does not delete local records.

## Shared release operations

Install the [shared Apogee CLI][cli] once with SwiftPM. These instructions
use Apogee 1.10.0. The app does not pin or build the tool. Run from the repository
root so Apogee loads [apogee.json](../apogee.json). Check the selected app,
platform (`IOS` or `MAC_OS`), version and installed tool revision before each operation.

[cli]: https://github.com/muhiro12/Apogee/blob/1.10.0/README.md#shared-cli
[mcp]: https://github.com/muhiro12/Apogee/blob/1.10.0/docs/mcp.md

```sh
xcode-select -p
xcodebuild -version
apogee --version
apogee doctor
apogee --help
apogee validate-metadata --output json
```

The metadata validation uses local files without credentials or network access.
It does not establish remote permissions, locale support or release readiness.
For an existing version, read `release-status` and `read-metadata` with an
explicit platform and version before proposing any updates. For a first release,
check each platform independently; do not assume a macOS version exists
because iOS is ready. Obtain a dry-run plan, review it, then apply only the
approved operation and read the result back. Review submission remains a
separate decision. Xcode Cloud owns formal app builds and archives.

A trusted MCP client may use the same executable through [Apogee MCP][mcp].
Use the root config's `appID` as `app_id`, with explicit `platform` and `version`
for version operations and absolute file paths for metadata and snapshots.
Omit `apply` for a dry run. Remote writes require `--allow-apply` on the server
and explicit `apply: true` after review. Keep credentials, remote snapshots and
plans in private storage, not in Git. The app ID selects Stally; it does not
restrict the permissions of an App Store Connect team key.

## App description

Each directory under `Metadata/` contains the version description, search
keywords and support URL for its App Store locale. Use Apogee to validate,
plan, apply and read back these files for the app identified by `../apogee.json`.
Use the same [privacy policy](https://muhiro12.github.io/Stally/privacy.html)
for each app-info localization.

Descriptions refer to the regional price shown before purchase instead of
embedding a single currency amount for every storefront. Subscription name,
description, period and pricing intent are maintained in the
[subscription reference](subscription.json). Apogee reads the localized version
metadata separately.

The free version can show one promotion selected on the device from a
[shared catalog](../docs/remote-update.md#app-promotions) fetched from GitHub.
A verified active subscription hides promotions even when iCloud sync is off.

## Monthly subscription

The app download is free. The subscription reference supplies the product ID,
period, base price and Japan override. Other storefronts use Apple's equalized
prices selected at configuration time. Later exchange-rate changes do not
automatically reprice a subscription. The offer covers all current and future
subscription territories. App distribution availability is configured separately.

The App Store Connect API payment plan is `UPFRONT`: the customer pays for each
one-month subscription period. It does not create an annual commitment.
The API's `MONTHLY` plan means monthly payments over a 12-month commitment and
is not this offer. See Apple's
[subscription pricing guidance](https://developer.apple.com/documentation/appstoreconnectapi/configuring-subscription-prices-across-territories).

Store configuration does not establish purchase/restore behavior, production
CloudKit synchronization, review approval or release readiness. Complete the
remaining checks in [distribution readiness](../docs/release-readiness.md).
