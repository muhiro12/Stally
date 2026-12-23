# Sample and Fixture Architecture

## Current Development Setup

Issue [#34](https://github.com/muhiro12/Stally/issues/34) applies to the new
five-model foundation. A normal `DEBUG` launch opens an explicitly local store
in the app sandbox at `Application Support/StallyDevelopment/Development.store`.
CloudKit is disabled for this store. Release continues to open the App Group
store with its existing CloudKit configuration. The October 31 replacement
removed the legacy-store guard and old schema definitions. Incompatible
prerelease installations may be reinstalled; no recovery adapter is provided.

Only initial creation of the development directory automatically seeds records. Reopening an
empty store, deleting all records, changing a preference, or updating the seed
definition does not seed it again. An existing directory is conservatively
considered already initialized, even if empty or left by a failed setup. A
failed open/save is surfaced by the existing startup error screen; the directory
and database are retained for diagnosis, never deleted or replaced by a fallback.
This is a single-app development setup, not a multi-process seed coordinator.

Existing shared and older development stores are neither moved nor deleted.
They are not shown by the default DEBUG route. This is explicit store selection,
not recovery from an error or a migration of earlier records.

### Developer Controls

Open the [Debug screen](diagnostics-access.md) to inspect the actual container
and change the next-launch preferences. The startup-error screen also provides
this entry for inspection even when the store could not be opened.

The preferences below are read only inside `#if DEBUG`, from standard local
UserDefaults rather than shared production settings. No custom Scheme is needed
for ordinary development. Native UserDefaults launch overrides can opt out for
an individual run; overridden controls are disabled with an explanation:

- `-development.automaticallySeedRecords NO`: create an initially empty local
  development store. Setting this after initial setup preserves existing records.
  Removing the override later does not backfill the opted-out store.

Every platform uses `com.muhiro12.Stally.Debug` for **Stally (Debug)**.
The app has its own sandbox and standard defaults, uses `stally-debug://`
links and imports the package type without registering as its owner.
It does not register production links or use App Groups, iCloud, push,
StoreKit purchases or the production update feed. The former
`-development.useSharedStore YES` override has no effect. Files can still
be explicitly exported and imported for testing. Existing installations
and their data are left in place. Check sync and purchases separately
with an intentionally provisioned Release build. Only the production
identity is used for TestFlight and App Store Connect.

Use a fresh, dedicated Simulator for initial-empty launch checks, or a temporary
URL through the library test API. Do not erase existing Simulator or device data
to repeat initial setup. There is no automatic reset or reseed control.

### Manual Sample Insertion

The [owner clarification on Issue #34](https://github.com/muhiro12/Stally/issues/34#issuecomment-6465665557)
adds a manual DEBUG action after initial opt-out or deliberate deletion. It does
not change the initial-only automatic policy. Existing next-launch preferences
remain useful and need no replacement with a new configuration system.

`DevelopmentSampleOperations` validates the actual open container before
inserting anything: exactly one writable on-disk configuration, the app-local
development URL without directory/file redirection, no App Group or CloudKit
container, the main context with no pending changes, and zero Items, Marks,
Periods, Photos, and Tags. An orphan or remaining Tag therefore prevents a
second graph from being inserted. Validation and insertion run synchronously
on the main actor and save through the existing rollback-on-failure boundary.
Neither an empty shared store nor a Preview container is a manual insertion
target. Unit tests substitute a disposable directory through internal helpers;
the public app entry cannot supply another target directory.

The existing seed definition still serves initial setup and Previews. The
manual action adds no persisted flag, schema change, reset, replacement, or
developer mode. Release/TestFlight never include the manual insertion
Operations or button.

### Representative Data and Reuse

`StallyDevelopmentSeed` owns one synthetic graph: five Items, five Marks, five
Periods, and three Tags. It covers two Marks on one day with different time
precision; unknown/year/month/day period precision; an ended and resumed
relationship; archived favorites; paused recording with retained history;
shared Tags and distinct same-name Tag identities; and an Item with no history.
Names, notes, and Tags resolve through the localized `DevelopmentSamples`
string catalog when each graph is created, using the current app locale. Initial
setup, manual insertion, and Previews share this localized definition. Saved
records retain their text after a language change, including any edits; existing
English development records are not rewritten or automatically reseeded.
The ordinary development sample graph contains no photo attachments. In the
“Cards with and without a photo” Xcode Preview, the backpack receives a
synthetic photo from the development assets. All Items shows it alongside
the text-only cards.

The [development store tests](../StallyLibrary/Tests/Default/Persistence/DevelopmentStoreTests.swift)
check sample names and tags in all five languages, persistence after reopening
and independent Preview stores.

The library builds the graph in one owned context and saves once. It is not a
public insertion operation on arbitrary user contexts. The DEBUG-only
`StallyDevelopmentStore.preview()` returns a fresh in-memory, CloudKit-disabled
container using the same graph. `LibraryPreview` supplies the existing MHUI theme
and isolated remote-update environment. Unit tests reuse that entry point while
keeping independent behavioral assertions. UUIDs are newly generated for each
new graph and survive reopening the same store; they are not exported contracts.
