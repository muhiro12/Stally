# Remote Update Control

Stally uses MHPlatform's standard App Store update controller with its own
[shared configuration](https://github.com/muhiro12/MHAppConfig/blob/main/stally/app.json).
The runtime endpoint is
`https://raw.githubusercontent.com/muhiro12/MHAppConfig/main/stally/app.json`.
The app identity is `com.muhiro12.Stally`, with App Store ID `6760996986`.

## Release Policy

Stally requires `features.remoteUpdate.schemaVersion` to be explicitly set to
`1`, independently of the configuration envelope's version and the policy revision.
The initial policy has revision 1, `requirement: null`, and no scheduled
requirements. Integration is active, but no minimum version is enforced before
the first public release. Future requirements use the package's validated
minimum version and UTC activation time. Increase the policy revision for every
change, including cancellation, following MHAppConfig's publishing contract.

An update blocks only after the required minimum is confirmed as publicly
available for Stally. Missing evidence or an unpublished minimum yields
`unavailable`. A failed refresh retains a confirmed requirement while its
evidence is fresh; expired evidence becomes `unavailable`. There is no
app-owned enforcement timer or arbitrary version floor.

## In-app announcements

Settings shows an Announcements section only when a published notice matches
the installed app version and current date. The initial release needs no
notice. To publish one later, add `features.announcements` alongside
`features.remoteUpdate` in Stally's existing configuration. Supply titles and
bodies in the app's supported languages, set any publication window or version bounds,
and keep items in display order. See the
[MHPlatform publication format and validator](https://github.com/muhiro12/MHPlatform/blob/1.26.0/Designs/Architecture/announcements.md).

The app receives both sections in the same startup or foreground refresh.
Announcement edits do not require a new app build or update-policy revision.
An empty items array, missing section, or invalid section clears displayed
notices after fetching. A transport failure leaves the last feed in the session
`MHAnnouncementStore`. Settings reevaluates visibility when opened and at second
boundaries while a feed is present. Notices use the app locale with the feed's language
fallback and never interrupt editing.

## App promotions

Release uses the shared
[house ad catalog](https://github.com/muhiro12/MHAppConfig/blob/main/house-ads.json).
The [catalog format](https://github.com/muhiro12/MHPlatform/blob/1.26.0/Designs/Architecture/house-ads.md)
is independent of the app-specific configuration. The library placement
requests it for confirmed free users on appearance and foreground entry.
The system HTTP cache applies. A failed load or empty selection hides
the placement and never affects access to the library. Stally supplies
its own App Store ID, control labels and reporting destination. The
HouseAds logger records catalog failures by category and numeric code
without the URL, catalog text, subscription state or library contents.
Cancellation and the absence of an optional Debug fixture are silent.

Debug reads only `house-ads.json` in the Debug app's Application Support
directory. To preview an unpublished catalog, copy it there after
installing the Debug app. Return to the foreground to reload.
No file means no promotion. SwiftUI previews use a synthetic item.

## Lifecycle and Writes

One `RemoteUpdateOperations` instance belongs to each platform environment.
Startup and foreground hooks restore and refresh policy through MHPlatform.
The package owns revision checks, publication lookup, cache coordination, and
evidence lifetimes. Stally logs preparation failures and evaluation reasons.

Every UI mutation of collection records and all writing App Intents
check the same service before mutating data or reporting success. The controller
merges retained evidence and reevaluates timed requirements at each check.
Stally explicitly uses
`allowWhenUnavailable` so ordinary local records remain usable offline without
adding networking to every edit. A confirmed required update always blocks.
Read-only queries and data export do not require mutation permission.

The required-update screen covers navigation and write-capable sheets while
preserving their existing view state and unsaved input. Its actions open the
Stally App Store page or retry policy preparation. Underlying controls and
accessibility content are disabled while the requirement is confirmed.

## Isolated Verification

SwiftUI previews and all Debug launches use isolated update services.
Adding `--stally-preview-update-required` to a Debug launch supplies a
synthetic, confirmed requirement for screen verification. Only Release
builds use the production feed and they ignore this flag.

Library tests cover blocked mutation and success effects, explicit offline
access, timed activation at the next write, cancellation, and disabled previews.
MHPlatform tests cover unpublished versions, retained requirements after a
failed refresh, and expiry of publication evidence. Local
validation does not publish MHAppConfig or prove App Store distribution.
