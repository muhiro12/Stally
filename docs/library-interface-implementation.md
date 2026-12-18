# Library Interface Implementation

## Direction

The app adapts the [accepted product behavior](product-behavior-design.md)
through shared Operations. Screen composition, labels and controls can evolve
without changing the stored records or published App Intent contracts.

One two-column `NavigationSplitView` owns browsing and selection. At regular
width, the detail area initially shows the full-width card grid. Opening a
card shows the Item alongside a sidebar of matching Items. The grid button
clears the selection and returns to the full-width library. At compact width
the grid occupies the leading column and the system provides Back navigation.

## Implemented Surface

- The grid toolbar provides Settings and a Tags menu for selecting and
  managing Tags. The collection filter offers All Items, Library,
  Favorites, and Archive in that order. Library is selected at launch and
  shows active items. All Items includes archived items. Favorites keeps
  archived matches in an expandable group.
- Consecutive photo cards use wider adaptive columns than text cards. The grid
  preserves the sort order and uses one column at accessibility text sizes.
  Cards show the Item name and Mark activity. Notes remain searchable and
  appear in detail. Search also matches names and Tags. Collections share
  the sort field (last Mark date, name or date added) and direction, initially
  showing recently marked Items first. The sidebar follows the grid's filter,
  Tag, search and sort order. Changing the Tag scope clears search.
  Item links and creation reveal the selected Item.
- A cover photo scales to fit the available width and maximum display height
  at its original aspect ratio. The card clips only the rounded corners.
  Rows align at the top. A short photo can leave room below it for the caption.
  The title, favorite indicator and activity share a Liquid Glass panel. The
  circular Liquid Glass Record Today button shows only its icon and sits in
  the upper trailing corner. Without a photo, a decorative stack and gradient
  sit behind the controls and the title can wrap across the entire panel.
  No placeholder is stored. The button adds one date-only Mark. Tapping the card or
  summary opens the Item. The card context menu and Item detail also offer
  timed Marks, a date editor, and undo for the last addition.
- The Item editor saves the name, note, representative link, period edits,
  Tags and ordered photos with captions together. Cancel discards the draft.
- Detail: independent favorite/archive/recording states, notes, link and photos,
  current and cumulative period readings with their calculation basis, Mark
  history and period history. Record actions precede Mark history so they do
  not move farther away as history grows. Pausing prevents additions while
  keeping existing Marks editable.
- At regular width the calendar button beside the collection filter expands
  the library calendar above the cards. At compact width it opens inline by
  default. The library and item calendars use horizontal paging and arrow buttons
  to browse Gregorian months through the current month. Below the Item calendar,
  the marked-day percentage counts distinct days with Marks from the local
  registration day through today, including both dates. Paging the calendar
  does not change this range. A future registration has no percentage.
- Periods support unknown, year, month or day boundaries. Correcting a
  mistaken ending edits the original period. Recording a genuine resumption
  adds a new period and preserves the previous ending. Removing a period in
  the Item editor takes effect when the person saves the Item.
- Tags: creation, rename, assignment, deletion and explicit reviewed consolidation.
  Similar names never merge identities automatically.
- Import & Export opens from Settings or a transfer link. It offers a native package with optional photos, a separate media-free JSON
  export, file selection and reviewed import. The photo toggle belongs only
  to package export. A new transfer clears previous completion feedback.
- Settings: optional paid iCloud sync, MHPlatform purchase/restore UI, support,
  privacy, terms and licenses. Sync changes apply on the next app launch.
  A separate Advanced destination contains the visible Debug entry, with Back
  navigation through Advanced to Settings.
- Diagnostics: Settings > Advanced > Debug opens inspection in every build;
  development-store and sample controls remain DEBUG-only. Startup failures
  retain a direct Debug sheet when no store is open.

Selection uses store-local identity for live rows; external links use UUID and
reject ambiguity. No saved navigation preference or public route is added.
Draft dates use Gregorian civil components without inventing missing parts.

[StallyActionLabel](../Stally/Sources/Components/StallyActionLabel.swift) owns
the shared localized titles and SF Symbols. [StallyActionButton](../Stally/Sources/Components/StallyActionButton.swift)
forwards the native button role and action. Screens own placement, disabled
state and confirmation. Compact icon-only controls retain their accessible
names. Record Today and Record Now distinguish date from minute precision;
resuming a period creates a new record.

## MHUI Presentation Ownership

MHUI owns shared typography, semantic colors, row insets, section hierarchy and
spacing. Stally owns record meaning, navigation, drafts and Operations.
Native sidebar chrome, content List/Form chrome and `MHContainerContent` keep
platform containers responsible for navigation and interaction. The sidebar uses
the native background. The balanced split style makes room for the sidebar
when an Item opens. The system chooses column widths and adapts to available
space. Compact navigation initially opens the grid and retains explicit transitions
for links, creation and deletion. `LibraryLayout` contains app-specific control,
photo and text-preview limits.

Settings > Simple Appearance switches MHUI from its default `.automatic` to
`.plain` across windows on this device. Item details and histories use native
list grouping, and forms use native row spacing. The library card grid and
photo controls keep their own layout and styling. The Settings toggle writes
through the same binding that drives presentation at the scene root. The
change takes effect while Settings is open, without replacing the library
session. Each screen owns its selection, editor drafts and displayed calendar
month so a list style change can recreate rows without resetting those choices.

## Verification Boundary

Check Simple Appearance in a single iPad session with development data.
Launching separately in each mode only verifies the initial appearance.

1. Note the original setting. Select an Item and move its calendar to a past
   month with a different length or starting weekday from the current month.
2. Toggle Simple Appearance in Settings. While the sheet is still open,
   check that the detail list behind it changes grouping immediately.
3. Dismiss Settings. Check the selected Item and compare the month heading
   with the first weekday and last day in the visible grid. Open the last
   day and check the full date on the day sheet. Return to the same month.
4. Switch back and repeat the checks, opening the first day this time.
   Confirm that paging back to the current month still works.
5. With an unsaved Item draft in a second window, switch both ways. Check
   that the form spacing changes while the text and input focus remain.
   Cancel the draft and restore the original setting even if a check fails.

Use the [release checklist](release-readiness.md#remaining-release-checks) for
navigation, transfer, accessibility, purchase and device checks. The
[November action-label review](https://github.com/muhiro12/Stally/blob/463711fd438078ba9ad52a1ff0810f139df8f301/docs/action-label-review.md)
records the symbol availability comparison and the English and Japanese
Simulator surfaces inspected at that revision.
