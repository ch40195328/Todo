CHANGES REQUESTED

# Flow review: feature/i01-capture (iteration 1, capture)

Reviewed: commit e57b6e7 against dev (f841aa3). Read-only review; no build or test run.
Sources: APP-FLOW.md (Approved), DESIGN.md (Approved), FSDs buckets-and-tasks.md and sprints.md (Approved), DECISIONS.md, UX docs buckets-and-tasks.md and sprints.md (both Draft; findings that rest only on them are not Blocking), docs/iterations/iteration-01-scope.md.

Paths are relative to `ToDoSprint/` unless they start with `docs/`.

## 1. AC coverage (iteration scope)

| AC | Implemented | Test that would fail if it broke |
|---|---|---|
| BT AC-1 | Yes | CoreInteractorBucketNameTests, CoreInteractorBucketListTests, BucketListViewModelTests, BucketsFlowDevTests (UI) |
| BT AC-2 | Yes | BucketNamePolicyTests, CoreInteractorBucketNameTests, BucketNameViewModelTests |
| BT AC-3 | Yes, from S-07 only (no S-08 More menu, see S2) | S-07 and S-08 title tests. No test that the S-05 bucket chip shows the new name (S5) |
| BT AC-4 | Partly, by scope: delete with the O-4 count. No undo toast, and nothing in sprints or Expired yet | CoreInteractorBucketListTests, BucketListViewModelTests, BucketsFlowDevTests |
| BT AC-5 | Yes | `test_BT_AC5_cancelDelete_clearsPrompt_callsNothing`, `test_BT_AC5_deletionSummary_writesNothing` |
| BT AC-6 | Yes | CoreInteractorTaskEditorTests, TaskEditorViewModelTests, DefaultBucketPolicy tables, Track 2 UI test |
| BT AC-7 | Yes | TaskDraftPolicyTests, TaskEditorViewModelTests, Track 2 UI test |
| BT AC-8 | Yes | EffortPolicyTests, TaskRowDisplayMapperTests, `test_BT_AC8_effortOptions_*` |
| BT AC-9 | Yes | Policy, interactor and ViewModel tests |
| BT AC-10, AC-11 | Yes | Policy, interactor, ViewModel and on-disk tests |
| BT AC-12 | Yes | ViewModel and interactor tests. The UI test's check cannot fail (S4) |
| BT AC-13 | Yes | Interactor, ViewModel and bucket detail stream tests |
| BT AC-14 | Yes | `test_BT_AC14_AC19_editedTask_survivesRelaunch_onDisk` and ViewModel tests |
| BT AC-16 | Yes, by construction (no network code) | No test names or covers it (S6) |
| BT AC-17 | Yes | Launch seed tests, BucketListViewModelTests, BucketsFlowDevTests |
| BT AC-18 | Yes | BucketDetailViewModelTests, Track 2 UI test |
| BT AC-19 | Yes | `test_BT_AC19_buckets_andLastUsed_surviveContainerRecreation`, on-disk task tests |
| BT AC-20 | Yes | S-09 and S-05 ViewModel and interactor tests |
| BT AC-21, AC-22, AC-50 | Yes | BucketNamePolicyTests tables, interactor and ViewModel tests |
| BT AC-23 | Yes | Policy boundary tables, counter tests |
| BT AC-24 | Yes | Policy and save-message tests. The "cannot be entered" half has no test (S3) |
| BT AC-25 | Yes | TaskOrderingPolicyTests, bucket detail stream tests |
| BT AC-26 | Yes | TaskRowDisplayMapperTests, Track 2 UI test |
| BT AC-30 | Yes | Interactor (including compensation) and ViewModel tests |
| BT AC-31 | Yes | Seed tests, including on disk |
| BT AC-49 | Yes | Policy, interactor and ViewModel tests |
| SP AC-41 (header) | Yes | `test_SP_AC55_AC41_mySprintHeader_updatesAtMidnight`, DefaultDayManager tests |
| SP AC-42 | Yes | DefaultDayManagerTrack1Tests (clock, time zone, calendar day), DayChangeScreensTests |
| SP AC-54 | Yes | RootViewModelLaunchTests, DefaultDayManagerTrack1Tests |
| SP AC-55 | Yes | Midnight timer tests, onboarding and header screen tests |
| SP AC-66 | Yes | RootViewModelLaunchTests, CoreInteractorAppLaunchTrack1Tests |

No in-scope AC is missing. AC-4 is partial only because its undo toast and the sprint and Expired parts are deferred by the iteration scope.

## 2. Findings

### Blocking

**B1. Swiping down the task editor with unsaved input does not show O-7.** `ToDoSprint/Features/Tasks/TaskEditorView.swift:41`
`.interactiveDismissDisabled(viewModel.hasUnsavedChanges)` blocks the swipe, but nothing happens: the sheet just bounces back. APP-FLOW S-05 says "Cancel or swipe down with unsaved input ... shows O-7; swipe is blocked meanwhile", and the APP-FLOW 4.1 diagram routes "Cancel or swipe down" to "O-7 Discard this task". Only "Cancel" (`TaskEditorViewModel.swift:148`) raises the prompt. A swipe attempt with unsaved changes should raise the same prompt as Cancel. Add a test for this.

**B2. O-7 "Keep Editing" is not reliably shown (known, being fixed in parallel).** `ToDoSprint/Features/Tasks/TaskEditorPrompts.swift:61`
"Keep Editing" uses `role: .cancel` inside a `confirmationDialog`. On iOS 26 the system can drop a cancel-role button from the dialog, so the APP-FLOW O-7 copy ("Discard" / "Keep Editing") does not appear, and `TaskEditorFlowUITests.swift:157-158` fails. This clears when the fix lands and that UI test passes. Check that "Discard Changes" / "Keep Editing" in edit mode shows correctly too.

**B3. No accessibility test covers the new screens (DESIGN rule 6).**
DESIGN.md rule 6 says accessibility is "checked in tests": all Dynamic Type sizes without truncating task titles, every control labelled, 44pt targets. The only audit is `ToDoSprintUITests/OnboardingAccessibilityUITests.swift:141-145`, and it covers S-01 only. Nothing tests S-07, S-08, S-09 or S-05 for labels, hit targets, or Dynamic Type at an accessibility size (task titles not truncated in S-08 rows and in the editor; bucket names in S-07 rows). The code looks right (`fixedSize` on titles, the `VStack` switch in `BucketListRow.swift:25-29`, `minHeight: 44` on chips and buttons). The rule still asks for a test.

### Should fix

**S1. The first-task invitation shows for any single empty bucket, not only Inbox.** `ToDoSprint/Features/Buckets/BucketListDisplayMapper.swift:33-37`
The rule is "exactly one bucket with no tasks", and the copy uses its name. So after the user deletes Inbox and creates "Work", S-07 shows "Work is ready for your first task." BT UX 3 says the invitation "shows whenever Inbox is the only bucket and the app holds no tasks at all", and APP-FLOW S-07 lists it under "first launch (Inbox row and "Inbox is ready for your first task." ...)". A user who deleted every bucket and made a new one should see the Populated state. The doc does not settle a renamed Inbox. Either limit the invitation to the seeded Inbox or ask the lead. `test_BT_AC17_invitation_notShownWithTwoBuckets` does not cover this case.

**S2. S-08 has no More menu ("Rename bucket", "Delete bucket").** `ToDoSprint/Features/Buckets/BucketDetailView.swift:20-27`
APP-FLOW 1.2 and 1.4 (Approved) give Bucket detail a trailing More (`ellipsis`, "More") with "Rename bucket" and "Delete bucket". BT UX 4 adds "pops to S-07 on delete" and "title updates in place on rename". The iteration scope does not list this as deferred, and the "Known" list for this review does not mention it. `BucketDetailInteractor.swift:3` says "no bucket rename or delete here". Either add it, or record the deferral in `docs/iterations/iteration-01-scope.md` so it is scheduled. If neither happens, this becomes Blocking.

**S3. AC-24 "cannot be entered" has no test.** `ToDoSprint/Features/Tasks/TaskEditorViewModel.swift:100`, `ToDoSprint/Features/Tasks/DeadlineCalendarView.swift:36-39`
The tests check `calendarLowerBound` and the save-time message. Nothing checks that `selectDeadlineDay` ignores a day before today, or that the calendar's `availableDateRange` starts today, so removing either guard would break no test. Add a ViewModel test: select yesterday, the day stays nil and the chip stays "Firm · Pick a date". Add a calendar check if feasible.

**S4. The UI test's AC-12 check cannot fail.** `ToDoSprintUITests/Track2/TaskEditorFlowUITests.swift:106`
`any(app, "label == %@", "Inbox")` also matches the "Inbox" navigation bar title behind the sheet, so the "Inbox must be preselected" assertion passes whatever the chip shows. Match only the chip (`taskEditor.bucketChip`, label "Bucket, Inbox").

**S5. AC-3 "shown everywhere" is tested for S-07 and the S-08 title only.**
No test renames a bucket while an editor is open, or before opening one, and checks that the bucket chip and menu show the new name (`TaskEditorViewModel.swift:191`, `+Display.swift:34-36`). BT UX 5 lists the S-05 bucket chip and menu among the places the new name must show.

**S6. AC-16 (offline) has no named test.**
Nothing in the app touches the network, so it holds by construction. The FSD AC still has no test. At minimum, note in the test plan that it is covered structurally. Better, tag one end-to-end test (the UI tests already run with no network dependency) as AC-16.

**S7. Moving a task to another bucket is not announced.** BT UX 4 "Task moved to another bucket" (Draft)
VoiceOver should announce "Call bank, moved to Home". No announcement is posted when an edit sheet saves with a changed bucket (`TaskEditorViewModel.swift:209`, `BucketDetailViewModel.swift:58-76`). APP-FLOW App-wide accessibility: "Rows leaving a list after a user action are announced."

**S8. The Track 1 UI flow is a developer smoke test only (known incomplete).** `ToDoSprintUITests/BucketsFlowDevTests.swift`
It covers the Inbox seed, a duplicate name, create and delete. No UI test covers rename (swipe or context menu), the No buckets state with "+" leading to the inline bucket name (AC-30), O-4 Cancel (AC-5), or the VoiceOver focus on a new row (DP-1 A). The unit tests cover the logic. The flows need one test-engineer UI test.

### Nit

**N1.** `ToDoSprint/Features/Buckets/BucketListContentView.swift:43`: the "Rename" swipe has no tint, so it shows the system grey. BT UX 3 asks for "system tint". `.tint(.accentColor)` would match.

**N2.** `ToDoSprint/Features/Buckets/BucketListContentView.swift:47-48`: the "Delete" swipe uses `.tint(.red)` without the destructive role, so the row stays until O-4 is confirmed. This is acceptable and matches the lead's note: DESIGN rule 5 is about expired tasks only, and the context menu item keeps the destructive role (line 52). Recorded so it is not "fixed" back to `role: .destructive`, which would remove the row before confirmation.

**N3.** `ToDoSprint/Features/Tasks/TaskEditorView.swift:51-53`: the deadline message is announced, but focus does not move to the deadline section. BT UX 6: "focus moves to the field they concern". With both title and deadline errors, the two announcements are posted back to back and the second may cut off the first.

**N4.** `ToDoSprint/Features/Tasks/TaskEditorView.swift:93-95`: the inline bucket section has a header "New bucket name" and a field with the same label and placeholder, so VoiceOver reads the text twice. BT UX 6 asks only for the field label.

**N5.** `ToDoSprint/Features/Buckets/BucketNameView.swift:42`: in rename mode nothing makes sure the cursor is at the end of the prefilled name (BT UX 5). The system usually does this; worth one manual check.

**N6.** `ToDoSprint/Features/Buckets/BucketDetailViewModel.swift:70`: `Date()` and `.autoupdatingCurrent` are used for `today` instead of the DayManager day. They are unused in iteration 1, but they will be wrong in tests and in time-zone edge cases once row wording depends on the day.

**N7.** An iteration gap to schedule, not a defect now. There is no expiry in iteration 1, so a task whose date has passed stays in S-08 showing "Due Wed 2 Jan". Any edit to it then fails with "Pick today or a later date." (`ToDoSprint/Domain/Policies/TaskDraftPolicy.swift:58`). The Expired bucket iteration resolves this. Until then, testers should expect it.

## 3. Checked and fine
- Tab shell: system `TabView` with "My Sprint" (`checklist`) first and "My Buckets" (`folder`). My Buckets has its own NavigationStack. Launch background with no tab bar behind the launch alert. "Can't open your tasks" has one "Try Again" and no message (APP-FLOW 1.1, S-L, SP AC-66).
- S-07 copy: title, toolbar labels, "No tasks" / "1 task" / "5 tasks", the No buckets state, and the O-4 title, messages and buttons for the zero, one and many cases. Rows read "Work, 5 tasks, button" and have custom actions "Rename bucket" and "Delete bucket". Full swipe is off on both edges. At accessibility sizes the count moves below the name.
- S-09: titles, placeholder, Done return key, the four messages in order with the existing bucket's spelling, the counter from 30 (in the field value and hidden from VoiceOver), the medium detent switching to large at accessibility sizes, Cancel without asking, and O-5 text variant copy.
- S-05: titles, "What needs doing?", focus in new mode only, chips with their labels, values and hints, the effort menu "1h" to "10h+", the segmented "Firm" / "Soft" / "Someday", the footer "Firm deadlines are labelled.", "Pick a date", no preselected day, Someday clearing the date, the caption, the counter from 110, the validation copy, the AC-30 inline bucket, O-5 and the O-7 copy.
- S-08: the large title is the bucket name. "+" "New task" opens the editor with this bucket. Empty state with `tray`, "Nothing in Work yet", "Add a task to keep it here." and "New task". Rows are ordered and the meta line leaves out the bucket name. The VoiceOver row label matches BT UX 2, including "Someday, no deadline" and "10 hours or more". Firm is shown as text, never colour.
- Day changes: the midnight timer (+1 s), time-change notifications and scene activation feed `dayUpdates()`. The onboarding rows, My Sprint header and editor calendar limit follow it with no message.
