# Receive Item text

The first release includes iPhone and iPad share-sheet intake
([issue #54](https://github.com/muhiro12/Stally/issues/54)). It adopts Cookle's
single-text input, automatic source-grounded on-device preparation, preview,
optional editing, and explicit Create. Only a text representation is loaded; no URL, file, image or batch input
is selected. No PCC, web fetch, external provider or automatic save. This is not
a portable format or Markdown template grammar.

Stally uses its existing Item input validation and its ordinary Item draft
mutation. The received text remains available while reviewing it. If the
model cannot produce a reliable metadata suggestion, the person can correct
the source and retry or explicitly enter fields manually. The deterministic
manual draft preserves the supplied text as a note without assigning a name or
link. No Mark, period, tag or photo is inferred or created in the extension.
Periods require the existing separate review of explicit facts in the main app.
A new Item has the same default recording, archive and favorite state as an
ordinary creation. Cancelling or a failed Create leaves records unchanged.

## Writer contract

Only the containing app can prepare the canonical default store, own native
CloudKit mirroring, or establish the App Group readiness generation. The
extension has no CloudKit entitlement. It cannot create a missing store.
The generation includes the containing app's identity, version and build,
schema version, store inode and owner-session nonce. The share review binds to
the owner session before preparation; policy refresh can be retried under the
same session, but an app restart or account transition requires a new review.
A stale or absent generation requires opening Stally first. The extension rechecks the generation under the nonblocking
App Group writer lock after the asynchronous update-policy check, opens a fresh
local-only context, and saves the displayed draft once. App-owned synchronous
writes including reviewed imports and Debug sample insertion use the same lock.
[Issue #57](https://github.com/muhiro12/Stally/issues/57): cold-start store
preparation alone can retry lock acquisition for up to two
seconds at 50 ms intervals, preserving synchronous App Intent dependencies.
The actual store-open operation is not retried; timeout surfaces a startup
failure without replacing or invalidating the existing store.
No operation suspends while holding it. A failed save rolls back; a successful
save does not depend on a later fetch or host completion.

The app's original private Remote Update cache remains authoritative, with the
existing default storefront selection. The app mirrors opaque retained evidence
to the App Group, binding the digest (or absence) to the generation. It pauses
sharing during policy preparation and publishes again only when the retained
file restores to matching evidence. The extension restores rather than
refreshes policy, validates the mirror under the writer lock, and refuses an
unreadable or changed snapshot. A known iCloud account transition invalidates
sharing until the containing app is reopened; the existing native account
session and sync preference remain separate from this readiness marker.

Debug uses `com.muhiro12.Stally.Debug.ShareExtension` and
`group.com.muhiro12.Stally.Debug`; Release uses
`com.muhiro12.Stally.ShareExtension` and the existing production group.
Debug never mirrors CloudKit or uses production update evidence. The simulated
Debug required-update environment does not publish a usable share generation.
Only iOS builds embed this Share Extension. Mac and visionOS existing targets
and Mac MCP are unchanged.

## Verification boundary

Synthetic store tests cover missing or stale readiness, writer contention,
explicit metadata-only creation, save validation, persisted records after
reopen, and update-mirror digest mismatch. Signed iPhone/iPad integration must
verify the App Group entitlements, first/new-build launch, selection and
cancellation, manual fallback and real preview/edit/Create, repeated taps,
owner refresh of the open Library, actual CloudKit export and independent
device delivery. The update-policy mirror and lock must also be tested with
app upgrades and an account transition while sharing. Native account sign-out
when the containing app is not running needs separate physical-device evidence;
the extension cannot claim iCloud account identity from a local readiness
marker alone. A local synthetic save or unsigned build is not a release gate
pass for those conditions.
