# Store resources

The first-release offer is free use on one device with optional paid
iCloud synchronization and removal of app promotions. The subscription does not add
iCloud storage capacity. Enabling or disabling synchronization takes effect on
the next launch, and ending a subscription does not delete local records.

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
