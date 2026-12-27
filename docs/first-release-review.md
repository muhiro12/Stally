# Initial release repository review

## November 24 external-photo diagnostic

Keep the current photo save path and schema. The Core Data
diagnostic can occur during a product operation on a local Simulator store.
Every checked save completed, and reopening the stores recovered the expected
photo bytes, including in the runs that emitted the diagnostic.

The investigation used the November 22 log and reproduced its signature on
`d60d454` with Xcode 27.2 (27B52) and the iOS 27.2 iPhone 18 Pro Simulator.
Each trial used a disposable disk store with CloudKit disabled.

| Experiment | Observation |
| --- | --- |
| Original cascade test in isolation | Three of 12 repetitions emitted the diagnostic. Markers in a separate run placed it inside the save immediately after inserting a large photo, before any deletion. |
| Same cascade test and same 2 MB synthetic bytes, saved through `ItemOperations.save` | One of 48 repetitions emitted the diagnostic. All retained-photo assertions passed. |
| Two distinct, valid PNGs over 2 MB, prepared and saved through the same Operations as the editor | All 24 standalone repetitions passed without the diagnostic. A further 60 repetitions in the same test run as the cascade test produced one affected PNG trial. Both photos matched the prepared bytes after saving and reopening. After deleting one owner and reopening again, the remaining photo matched and its optional thumbnail equaled the prepared value. |
| One app-style container for 60 photo saves, followed by export and apply to a second store | The original store reopened with all 60 payloads intact. During import, Core Data emitted the diagnostic for 60 interim references belonging to the destination store. All 60 imported payloads matched after reopening that store. |

Core Data logged a missing path while cloning an external `.interim` file
into its temporary `.LINKS` directory. The affected valid-PNG trial also logged
a failed open of the destination. During that event, filesystem sampling saw
the `.LINKS` parent without the named subdirectory. The two-process reproduction
below traces how that destination can disappear.

`PhotoPersistenceTests` now compares saved and reopened bytes with the input
PNGs and checks the surviving fixture's preview against the generated thumbnail.
`TransferMediaTests` also checks a large imported photo in a reopened disk store
after a records-only update. Retain the original cascade test and
diagnostics. Investigate a failed save or any missing, swapped or changed
payload as a persistence defect. The existing physical-device and CloudKit
qualification in [release readiness](release-readiness.md) remains open.

The final suite passed all 192 tests in 45 suites (333 executions, zero
failures or skips). Its log contained no external-photo clone diagnostic.
The Stally Simulator build and repository rules also passed.

### Cause of the missing temporary directory

Two standalone Simulator processes each opened a separate SwiftData store
with one model and an external binary attribute. They used no Stally code.
The first process saved a 2 MB payload and kept its container open. Store
locations stayed independent of the temporary-directory setting. In each
trial the first process saved again while the second process was alive and
once more after it exited.

| Temporary directories | Second process operation | First process result across three trials |
| --- | --- | --- |
| Shared | Open its store and wait | Its reference directory survived in all three. Both later saves in each trial were free of the diagnostic. |
| Shared | Save a 32-byte value | Its directory disappeared in all three. Both later saves in each trial logged the clone error. |
| Shared | Save a 2 MB value | The same directory loss and clone errors occurred in all three. |
| Separate | Save a 2 MB value | Its directory survived in all three. Both later saves in each trial were free of the diagnostic. |

In an additional shared-directory trial, LLDB traced the second process's
Core Data cleanup (`_PFGarbageManager`) through Foundation to `rmdir` on the
first process's exact `.LINKS` subdirectory. The first process then tried to
clone into that same missing directory. Both stores were still open. Reopening
the first store recovered all three payloads byte for byte in every trial.

This establishes a cause for the reproduced diagnostic. The November 22 log
used the Simulator's device-wide temporary directory and recorded the same
missing destination. It did not capture the removing process, so attribution
of that particular event remains an inference. The installed Simulator app
has its own data container and `tmp` directory. Apple's
[file system guide][app-file-system] describes this layout. Sharing the App
Group store does not by itself share a process's temporary directory.

[app-file-system]: https://developer.apple.com/library/archive/documentation/FileManagement/Conceptual/FileSystemProgrammingGuide/FileSystemOverview/FileSystemOverview.html

## November 22 publication follow-up

The implementation verified for this follow-up is
`e058928de902f3c203edc36d1445483b1c280dfd`. The observed public `develop` base
was `d4e11463fc9a932a348a9cdff70d747df95183c9`; the outgoing implementation
contains three commits. The documentation commit carrying this record does not
change executable inputs. PR #35 records its final publication SHA and Cloud
result. `main` remains the provisional baseline
`709e2935ac021d9534998ce6cde43c7e990e3290`.

### Current behavior and review scope

Since the November 14 review, text assistance also stages reviewable Period
candidates, preserves complete source passages, offers explicit text replacement,
and makes exclusion of unreviewed Periods an explicit action. These remain
unsaved drafts until ordinary Save. Subscription guidance is in the Settings
section footer. The [input-assistance contract](item-input-assistance.md)
describes the current behavior.

The November 22 source and publication review covered every outgoing commit,
its metadata and changed files, relevant callers, and regression tests:

- `89a1205` maps whitespace-normalized matches through UTF-16 offsets back to
  original source spans. Whitespace removal that joins Unicode graphemes no
  longer shifts the returned note. The parameterized regression covers joined
  flag characters before and within the matched passage.
- `cdef1ba` requires a generated action to occur in the passage used to classify
  its particular date. A purchase in a separate clause cannot turn a repair date
  into a purchase. The test uses the production inference path with a controlled
  classifier; it is not evidence of actual model accuracy.
- `e058928` resolves identities for both added and removed Tags before mutating
  an Item draft. An ambiguous removal rejects the whole save, preserving saved
  metadata and assignments. The regression introduces duplicate identity from
  another context and verifies the saved graph remains unchanged.

These changes preserve the five-model schema, portable-file format, public
identifiers, date meaning and ownership rules. This focused follow-up does not
repeat the full November 14 contract review or qualify release distribution.

### Current verification

Verification used the selected Xcode 27.2 (27B52), iOS 27.2 (24B8117), and an
iPhone 18 Pro Simulator for automated library tests and the consumer build.
Both full test runs used the clean `e058928` source snapshot.

- Full StallyLibrary suite: **183 tests in 41 suites**, **323 executions**
  including parameterized cases, passed in both runs; zero failures or skips.
- Full Stally app build: zero captured or native build errors/warnings.
  App Intents extraction contains 40 actions, five entities and two enums.
- Project-pinned strict SwiftLint, repository rules and whitespace checks passed.
- The confirming library run has zero captured warnings and no native build or
  runtime warnings. Its 28 diagnostic entries were individually matched to
  nine passing negative tests and exact source hashes: malformed image rejection,
  unreadable-store preservation, and deliberately forbidden saves/rollback.
- The first library run emitted an irrelevant no-AppIntents-dependency metadata
  extraction warning. The confirming run set `LM_SKIP_METADATA_EXTRACTION=YES`
  only for the library test build, whose sources contain no App Intents. The
  normal app build retained metadata extraction.
- Passive Betterleaks 1.9.0 scanning of the three outgoing implementation commits
  found no secrets. Contextual review found no unintended personal data, private
  artifacts or machine-specific content in that outgoing range. The final
  publication review also covers this documentation commit.

### Retained diagnostic uncertainty

The first full run emitted two Core Data external-photo reference clone errors
(four mirrored log entries) involving missing interim files in a disposable
`test.store` fixture. All tests passed, including scoped deletion and retained
photo-byte assertions. The second full run did not reproduce these entries.

The diagnostic resembles the intermittent observation already tracked in #8;
this follow-up does not establish its cause, classify it as expected negative
output, or claim it is fixed. The related core persistence test and photo-storage
paths were not changed by the three outgoing commits. No regression from these
commits or lost saved photo was demonstrated. Keep the original result bundle
and log separate from the confirming run and resolve this uncertainty during
release qualification.

No manual app interaction, physical-device qualification, actual model-output
evaluation, signed archive, Store submission, merge or release is established by
this follow-up. PR #35 remains the owner-review gate for the exact candidate.

## Earlier Simulator and provider checks

On October 31, Simulator interaction covered repeated Marks and UUID-specific
Undo, Tag consolidation, package export and reviewed import. Shortcuts ran Find
Items, Record Today, Get Time Together, Export Stally Library and foreground
import review. On November 2, Export Records as JSON returned a media-free
document from Shortcuts. The November 12 iPad Simulator checks covered report
copy/share, dragging an Item link into search, cancelling import review after
file selection and
visible rejection of an unsupported version. An app-context provider probe
retained package and JSON inputs after the source files were removed.

The Files-to-Stally drag did not complete the app switch. Provider and picker
results cover different entry points. The [dated verification record](https://github.com/muhiro12/Stally/blob/1ff296ed7ccc0a7d3c93879a4393993c5beca4f5/docs/remaining-capabilities-implementation.md#november-12-native-transfer-verification)
retains the individual runs, including the unexplained package sizes shown in
Shortcuts Recents. Device and accessibility checks remain in
[release readiness](release-readiness.md#remaining-release-checks).

## November 14 scope and result

The November 14, 2026 review covered the full local `develop` candidate for
PR #35, starting at `214cf30a1badca4e1104f1324161df3b9c9cd9fb`.
`main` at `709e2935ac021d9534998ce6cde43c7e990e3290` is a provisional baseline,
not a previously released version. The review followed the
[first-release contracts](first-release-contract-summary.md) and checked their
implementation, including paths analogous to the recent Mark and Tag fixes.

The repository blockers found below are fixed. No change to the accepted model
schema, file-format pair, public identifiers, date meaning, or ownership policy
was needed. This is repository and Simulator evidence, not distribution approval
or proof of real-device synchronization. External services were not changed.

That review's verified implementation ends at `2a42419`. Corrections were committed on
`develop` as `5533754` (mutation isolation), `89c4598` (privacy declarations),
`6e49cf3` (Intent review preparation) and `2a42419` (delayed edit validation).
The review record follows those commits. That review itself made no push or
merge into `main`; later publication evidence is recorded in PR #35.

### Publication re-review

The subsequent pre-push review found a regression in `5533754`: deleting a
Mark, Period or Tag whose affected Item UUID was ambiguous saved the deletion
before the caller refresh reported an error. A failing operation therefore
appeared to leave records unchanged while it had already removed them.
Deletion now resolves every affected Item identity in the writer before
mutation. `RecordDeletionTests` reproduces all three paths and checks both the
error and the untouched saved graph. This additional fix preserves the same
schema and deletion contracts. The verification counts below describe the
initial review; publication evidence includes the additional regression test.

## Findings and corrections

The initial-review findings below were present at the starting candidate. They are not regressions
introduced by `214cf30`; there is no shipped version against which to claim a
release regression.

| Priority | Trigger and impact | Correction |
| --- | --- | --- |
| Before publication: saved-data correctness | Another writer saves while a retained Item, Mark, Period, or Tag is still displayed. A later state, relationship, or record mutation can restore unedited scalar fields, including Item metadata and registration timestamps; Mark addition can ignore a saved recording pause. | Resolve unique saved identities and mutate an owned fresh context. Re-fetch affected observed models after saving. Apply this across additions, corrections, deletions, Item states and Tag assignments. |
| Before publication: delayed editing | An open Tag name editor submits its old name after another rename, even without a user change. | Retain the original name and reject a changed saved name before mutation. Immediate Rename Tag commands retain explicit replacement semantics. |
| Before publication: photo order | A stale Item editor adds, removes or reorders photos after another writer reordered the original attachments. Position rewriting can restore the old order. | Recheck the original attachments' relative order before any list change. Reject the entire stale save. Caption-only edits retain the newer order; unrelated arriving photos are preserved. |
| Before publication: bounded deletion | Duplicate Item UUIDs appear after tag consolidation was reviewed. Set comparison hides duplicate membership and permits an unreviewed reassignment/source deletion. | Recheck membership cardinality and unique resolution of affected Item identities before mutation, including a duplicate outside those relationships. |
| Before publication: distribution declaration | Transfer code uses file attributes and available disk space, and preferences use the App Group; the app manifest declared only app-local UserDefaults. | Declare the matching required reasons and verify the built app contains the source manifest. See the [privacy declaration mapping](release-readiness.md#repository-privacy-declarations). |
| Implementation follow-up, completed | Review Import's foreground Intent performed full snapshot preparation synchronously on the main actor, unlike the ordinary transfer UI. Duration depends on library size; a runtime hang was not demonstrated. | Use the existing asynchronous preparation worker, then recheck cancellation, account session and pending import review before presentation. No automatic import or new public interface. |

The write-context fix does not serialize CloudKit delivery or writes from other
processes with a local transaction. Stale-editor checks protect a reviewed local
submission; they do not promise distributed conflict resolution.

## Contract and implementation coverage

| Boundary | Evidence and assessment |
| --- | --- |
| Persistence and identity | Compared the five SwiftData models, defaults, optional relationships, cascade/nullify rules, UUID lookup and consolidated schema with the accepted model design. Checked shared-store location, same-store sync choice and visible open failure without fallback. |
| Records and editing | Reviewed all Item/Mark/Period/Tag mutations and Item drafts. Tested multiple same-day Marks, pause/archive independence, retained dates and registration metadata, end/resume, stale submissions, rollback, deletion scope and reopen. |
| Period meaning | Checked unknown/year/month/day civil dates, conservative overlap checks, gradual conflict repair and qualified readings. Unknown or invalid histories do not become invented numeric totals. No redesign was needed. |
| Transfer | Checked the exact `(1, "1.0.0")` pair, required versus null fields, UUID/kind/owner checks, no deletion from absence, explicit conflict selection, omitted media preservation, all-or-nothing save and stale review. Inspected staged file validation, resource checks and asynchronous preparation. |
| Photos and input assistance | Checked owned image data, byte preservation versus transformation, native supported formats, metadata and preview handling, atomic draft application, source-grounded text suggestions, cancellation and explicit review/save. Actual model quality remains hardware qualification. |
| Published interfaces | Compared all 40 action identifiers and parameter names/types/optionality, source defaults, results, five entities and two enums with the App Intents inventory. Checked required authentication, five delete confirmations plus consolidation, guarded writes, query identity resolution and shared ordering. |
| Platform wiring | Checked fixed bundle/App Group/CloudKit/UTI/preferences/product identifiers, package and JSON adapters, route parsing and app navigation, saved sync choice versus entitlement, update guard, no-ads runtime composition and source entitlements. Registry/signature truth is a separate qualification. |
| Localization and documentation | Audited all five catalogs for English/Japanese coverage and stale keys. Proper names and placeholder-only entries explain the source-copy notices. Static unused candidates were not deleted. Checked local documentation file links. |

## November 14 verification

- Xcode selected by `xcode-select`: Xcode 27.2, build 27B52.
- Full library contract: **160 tests in 39 suites passed** on the dedicated
  iPhone 18 Pro / iOS 27.2 Simulator after the final implementation changes.
  New regression tests first failed on the affected implementations. The suite
  covers same-container and separate-container saves, disk reopening, related
  mutation paths and the pre-existing stale Mark/Tag/Period guards.
- New coverage is in `RecordAdditionTests`, `RecordMutationIsolationTests`,
  `TagEditingTests`, `PhotoEditingTests` and `OrganizationTests`.
- Formatter, repository SwiftLint/boundary checks and `git diff --check` passed.
- Native Stally Simulator build passed with no reported build diagnostics.
  Metadata extraction produced 40 authenticated discoverable actions, five
  entities and two enums. The built privacy manifest matches the source.
- Japanese Simulator UI: Today and Now add two Marks; Undo removes only the
  acknowledged addition; date correction updates immediately; Period resume,
  ending and scoped deletion work; pause disables addition while retaining
  history; favorite, archive and Tag assignment update immediately. Review-created
  records were removed without deleting existing records.
- Targeted Tag name UI: create, rename, reopen and verify the saved name, then
  delete only the review-created Tag. Existing Tags and their Item counts remain
  unchanged. The run explicitly selected the isolated DEBUG development store.
- Both interaction sessions and verification runs were ended. Xcode was restored
  to its original `Stally` scheme and `My Mac` destination.

Expected negative tests emit diagnostics for read-only saves, a corrupt
development store and invalid images. Passing those tests is not a claim of an
empty runtime log. The interactive mutation pass showed no persistence failure
or crash; Simulator/framework warnings were not associated with failed actions.

## Remaining work outside this repository review

No known repository blocker from the November 14 review remains. The November
24 investigation above records the disposition of the photo diagnostic.
Before distribution, complete the separate [release qualification](release-readiness.md): signed
archive and toolchain acceptance, production CloudKit/account transitions,
purchase/restore/lapse behavior, installed Universal Links, saved Shortcuts and
locked-device execution, representative device file/photo providers, eligible
Apple Intelligence hardware, and Store metadata/disclosures. This review did
not repeat a full language, device-size, accessibility or release-flow matrix.

Optional future improvements are narrower import-review invalidation after
unrelated saved changes, more selective entity-query fetches for large libraries,
and clearer recovery navigation after a stale-editor refusal. The current
whole-library import check and explicit dismiss/reopen behavior preserve data;
these improvements do not require changing the first-release contracts.
