# Review: APP-FLOW.md against DESIGN.md

Reviewed: `docs/design/ux/APP-FLOW.md` (Draft) against `docs/design/DESIGN.md` (Approved), plus Apple HIG conventions for iOS 26.
Section references point to APP-FLOW.md unless stated. DESIGN rule numbers are R1 to R6.

## Tap counts (counted independently)

A "tap" is one tap. A swipe or long press is not a tap, but it is counted as one interaction so that the count is not flattered.

| Flow (starting point) | Steps | Count | Limit | Result |
|---|---|---|---|---|
| Open My Buckets (My Sprint) | tab, or toolbar button (D-1) | 1 | 1 (R1) | Pass |
| Create task, saving (after sheet opens, default chips) | type, Save or Return | 1 | 2 (R2) | Pass |
| Create task from My Sprint | "+", Save | 2 | 2 (R3) | Pass |
| Create task with a non-default effort | "+", effort chip, pick value, Save | 4 | not capped | OK, but R2 only counts the defaulted path |
| Create task with Firm deadline | "+", deadline chip, pick Firm, pick date, close picker, Save | 6 or more | not capped | Not covered by R2 (see N-3) |
| Mark done (My Sprint row) | done button | 1 | 2 | Pass |
| Mark done on a Next sprint row | done button, behaviour undefined (P-2) | 1 or undefined | 2 | Gap (S-3) |
| Carry (check day or later) | card, "Carry to next sprint" (D-6 A) | 2 | 2 | Pass only with D-6 A |
| Carry with D-6 B | card, "Decide", option | 3 | 2 | Fails |
| Carry before the check day | no entry point | n/a | 2 | Not possible (see S-3) |
| Send back (My Sprint row) | swipe, button | 1 swipe plus 1 tap | 2 | Pass, but gesture-only (S-8) |
| Send back via editor | row tap, "Send back to bucket" | 2 | 2 | Pass (needs D-3 A) |
| Pull existing tasks, This sprint (D-7 A) | "Add tasks", select one, "Add 1 task" | 3 | 2 | Fails |
| Pull existing tasks, Next sprint (D-7 A) | "Add tasks", segment, select, confirm | 4 | 2 | Fails |
| Pull existing tasks (D-7 B) | "Add tasks", select, confirm, dialog choice | 4 | 2 | Fails |
| Pull one task from a bucket | My Buckets, bucket row, swipe, choice | 3 taps plus 1 swipe | 2 (R3 starts at My Sprint) | Fails |
| Extend an expired task (+1 day) | My Buckets, Expired row, swipe, "+1 day" | 3 taps plus 1 swipe | no rule | OK |

The document's own counts in 4.3, 1.4, 6.2 and D-6 and D-7 are correct. The problem is what the document does with them, not the arithmetic.

---

## Blocking

### B-1. Pulling existing tasks into a sprint cannot meet R3 under any option (6.2 item 1, S-04, D-7, 4.2)
R3 says "every sprint action (add a task, done, carry, send back to bucket) takes at most 2 taps from My Sprint". Adding an existing task to the sprint is the main way to put tasks in the sprint. It takes 3 taps at best and 4 under D-7 B or for the Next sprint under D-7 A. The document reads "add a task" as "create a task" and asks the product owner to confirm.
- This is an unresolved conflict with an Approved rule, so the document cannot be approved as it stands.
- Whichever reading the owner picks, the document must say so in 1.3 and S-04. If the strict reading wins, the S-04 flow does not comply. If the narrow reading wins, DESIGN.md needs a wording fix, and that is the owner's call.
- The bucket-side path (S-08 swipe, O-3) is 2 interactions from a bucket but 4 from My Sprint. It is not a rule failure on its own, since R3 starts at My Sprint.

### B-2. Expired rows show red through the Delete swipe, which contradicts R5 and section 1.3 (S-10, 6.2 item 3, 1.3 last bullet)
R5: expired tasks "never use red". The document states in 1.3 that "Expired tasks never use red", then in 6.2 item 3 and S-10 leaves the system destructive Delete swipe, which is red, on every Expired row. The two statements contradict each other.
- A red swipe button shows only on swipe, but "never" has no exception in R5, and the anti-goals say "no guilt, no red badges".
- Fix: either give the Expired-row Delete swipe a neutral tint (a standard `tint`, not a custom control), or get the owner to add the exception to DESIGN.md. Do not leave 1.3 saying "never red" while 6.2 allows it.

---

## Should fix

### S-1. R5 "never an alert or a modal" is not respected on expired-task screens (S-10, S-11, S-12, O-5, 1.3)
1.3 says expired tasks never use "an alert or a modal", but S-11 is a modal sheet, S-11 and S-10 show the O-5 alert on save failure, and O-4 (a confirmation dialog) names Expired tasks in its message. User-initiated sheets and error alerts are probably not what R5 means (it targets announcements about the lapse), but the document claims a rule it does not follow literally.
- Fix: narrow the 1.3 sentence to what is true: "Nothing announces that a task expired with red, a banner, an alert or a modal", or change the flows. Keep the S-11 sheet user-initiated only.

### S-2. The undo toast and the "Add to this sprint?" bar are custom, non-sprint-specific elements (1.3, O-1, O-2, D-4 A, 6.2 item 2)
R4 allows custom visuals only if sprint-specific. A toast for "Deleted bucket", "Marked done" and "Deleted task" is not sprint-specific. The document admits this and defers to the owner. It is a known R4 deviation that is not yet signed off. The O-2 bar (D-4 A) adds a second custom transient element.
- Fix: record the owner's decision before Approval. If kept, state that it uses only system glass, system type and a system `Button` for Undo.

### S-3. Two R3 actions have gaps (S-02 row interactions, P-2, 4.3)
- "Next sprint rows have the same actions" (S-02) includes the done button, but P-2 says Done on a Next sprint task is undefined. The flow shows a control with no defined result.
- Carry has no entry point before the check day (day 6, 13, 19 or 26), and 4.3 shows the card is hidden before then. R3 lists carry as a sprint action reachable in 2 taps. This is probably intended (carry is a wrap-up concept), but the document should say so.

### S-4. The undo toast times out in 6 s, which is a problem for VoiceOver and Switch Control (O-1, P-3, R6)
R6 requires every flow to be completable with VoiceOver alone. O-1 says "VoiceOver announces it and the Undo button is reachable", but a 6 s limit with no stated accessibility behaviour is a risk, and P-3 leaves it as a proposal. The main body does not state any rule.
- The toast has no defined position inside a sheet: it is drawn "above the bottom bar", but "Added to next sprint" (S-03b) and the undo during S-03a (SC AC-42) happen while a sheet covers My Sprint. As written, the toast would be hidden behind the sheet.
- Fix: state where the toast appears when a sheet is up, and state the timing rule for assistive technology in O-1 itself.

### S-5. The toast copy can truncate a task title (O-1 copy "Deleted “Call bank”", R6)
R6: no truncation of task titles at any Dynamic Type size. The toast includes the title, which can be 120 characters (BT AC-23), in a capsule above the bottom bar. The document only states non-truncation for the row (S-02).
- Fix: either state that the toast wraps to multiple lines at all sizes, or drop the title from the copy.

### S-6. R6 coverage is thin: Reduce Motion, Increase Contrast and 44pt targets are mostly unaddressed (S-01, S-02, 1.3)
- Reduce Motion and Increase Contrast are not mentioned anywhere in the document. Motion exists in the toast slide-in, rows leaving lists after a choice, the card changing state, and sheet transitions. Liquid Glass elements (toast, bordered glass chips, prominent glass button) need an Increase Contrast fallback stated.
- 44pt is stated only for the done button (S-02) and the onboarding button (S-01). Not stated for: the "Not now" button on the card, the "Add" and "Skip" row buttons (S-03b), the three choice buttons (S-03a), the chips (S-05), the toast "Undo" button, and the toolbar icon buttons.
- Fix: add a short accessibility section at app level covering these, so the feature docs inherit it.

### S-7. The wrap-up card nests a button inside a button (4.3 "Card content")
"The whole card is a button" plus "a trailing 'Not now' button". Nested interactive controls create a poor VoiceOver experience (one element swallowing the other) and a small, easily mis-tapped target. This also affects the 2-tap carry path in R3, since a mis-tap on "Not now" sends the card to its compact state.
- Fix: make them two separate, sibling accessibility elements, each at least 44pt.

### S-8. Send back to bucket and Pull in are reachable only by swipe or long press from rows (S-02, 4.3 tap counts)
Swipe actions and long-press menus are hidden gestures. They are standard iOS, and VoiceOver exposes them in the Actions rotor, so this is not a failure of R6. However, the document's own R3 count for "Send back" is "1 tap after the swipe", and the only visible-control path is the editor (row tap, then the button), which depends on D-3 A. With D-3 B the visible path is not defined.
- Fix: state that the editor or details screen carries "Send back to bucket" under both D-3 options.

### S-9. The "no required fields beyond the title" anti-goal is broken when no bucket exists (S-05 state "No bucket exists", BT AC-30)
When no bucket exists, the bucket chip is replaced by an inline "New bucket name" field, and saving requires it. That is a second required field, in the main capture flow, for the one time a user has deleted all buckets. Also, Firm and Soft require a date (S-05), which is a user choice but is a required field once chosen.
- Fix: the bucket-name case should say how it avoids a blocking field, for example by prefilling a default name. This is a copy and default question only, not a new feature.

### S-10. Three buttons per row in the Sprint check (S-03a, D-6 A) pull against "calm and quiet" and "no dense tables"
D-6 A is the only option that satisfies R3 for carry, so it is the right pick for the rule, but 3 bordered buttons under every task, stacked vertically at accessibility sizes, makes a long and noisy list. It also gives VoiceOver the same "Done", "Carry..." labels on every row, so each label needs the task title in it ("Done, Call bank").
- Fix: specify per-row VoiceOver labels and a quiet button style (borderless, not bordered), and state the layout at accessibility sizes.

### S-11. Return key cannot be labelled "Save" (S-05 item 2)
"Return key 'Save'" does not exist among the standard return key types (`UIReturnKeyType` and SwiftUI `SubmitLabel` offer Done, Go, Send, Next, Continue and others, but not Save). The document should use a standard label so it does not rely on a custom keyboard.
- Fix: write "Done" (or "Go") and keep the toolbar "Save" as the explicit control.

### S-12. Extend sheet in a medium detent cannot hold its content (S-11)
Segmented control, two quick options, a graphical DatePicker, footer and Save will not fit a medium detent on any iPhone, and not at all at accessibility text sizes. R6 requires all Dynamic Type sizes.
- Fix: say the sheet scrolls and can expand to large, or use the large detent.

### S-13. Sheet stacked on sheet (1.3, S-04 from S-03b, S-05 deadline "popover/sheet", S-11 from S-12)
"Add other tasks" opens the picker sheet on top of the Wrap-up sheet; the deadline chip opens a "popover/sheet" from inside the editor sheet. HIG discourages stacked sheets and prefers a push within the existing navigation stack. A popover on iPhone adapts to a sheet unless set otherwise.
- Fix: push the picker inside the Wrap-up NavigationStack, and state the deadline control's presentation (inline DatePicker or push).

### S-14. The toolbar of My Sprint is crowded and unlabelled (1.4, D-1 B)
My Sprint has four toolbar items (More, "Add tasks", "+", and under D-1 B a "My Buckets" button, which 1.4 does not list at all, so D-1 B contradicts the toolbar map). With D-5 B it would have five. The "text.badge.plus" icon next to "+" is easy to confuse. Icon-only buttons need accessibility labels, which the document does not state.
- Fix: list the D-1 B button in 1.4, and give each icon button a stated accessibility label.

---

## Nit

### N-1. The More menu is placed leading (1.4)
iOS convention puts the More (ellipsis) menu in the trailing group. The leading slot is for Back or Close. Move it.

### N-2. Swipe order and full swipe (S-02, S-08, S-10)
Specify that full-swipe is off on trailing actions, so that a long swipe cannot trigger Delete (no confirmation exists, only an undo toast). Put Delete on the outer edge per HIG.

### N-3. Non-default paths are long and are not counted by R2 (S-05)
R2 counts saving only. The effort chip is 2 taps to change (menu, value), and Firm with a date takes 4 to 6. That is allowed by the rule, but the deadline control (type, date, close) could be shortened by using an inline expanding DatePicker rather than a separate view.

### N-4. Example dates are inconsistent (2.1, S-02, S-03b, S-11, O-2)
"Sat 10 Jan" (onboarding), "Fri 10 Jan" (rows, O-2), "Thu 10 Jan" (S-11), "Sat 12 Jan" and "Mon 7 Jan" cannot all be right. Jan 10 is the same weekday in all of them. Use one calendar.

### N-5. Imperative caption on the Expired screen (S-10 item 2)
"Extend, finish or delete them." is a command, in a screen meant to be "housekeeping, not blame" and "suggest, don't command". Consider "Tasks whose deadline has passed." only.

### N-6. "Carried 2 times" is a counter shown on rows (S-02 task row, SP AC-40)
A growing count is close to a guilt metric or a streak in reverse. It is required by the FSD, so keep it plain text and keep it out of any emphasis, but flag it to the owner against the "no guilt, no streaks" anti-goal.

### N-7. Confirmation dialog used as a chooser (1.3, O-3)
"Add to this sprint" and "Add to next sprint" are alternatives, not a confirmation. A `Menu` on the swipe or toolbar item is the standard control for choosing between two actions. Not a violation, but it is a dialog on a path that R3 counts, and the 1.3 sentence "confirmation dialog for exactly two things" describes it as a confirmation.

### N-8. Cancelling the editor with typed text (S-05, 1.3)
The document does not say what happens when the user swipes the sheet down or taps Cancel with text typed. HIG expects either a state-preserving behaviour or a confirmation when content would be lost. Say which.

### N-9. Title field must wrap (S-05 item 2)
The title allows 120 characters. State that the field is multi-line at large sizes, so the title is never truncated while typing (R6).

### N-10. Liquid Glass layering (1.3 O-1, S-05 chips, S-01 button)
Glass belongs on controls and navigation, not on content. The toast sits above a (glass) tab bar under D-1 A, which is glass over glass. State that the wrap-up card is a plain grouped row, not glass.

### N-11. Header wording of the Next sprint section (S-02 item 6)
"Next sprint · starts Sun 13 Jan · 6h" is long for a section header at accessibility sizes. State that it wraps.

---

## Checked and passing

- Feel: My Sprint first, native components, calm layout, neutral wording of "Due 3 days ago" and no red badge, all hold in the structure.
- R1: pass under both D-1 options.
- R2: title focused, defaulted chips, 1 tap to save after typing.
- R5: wording is plain text ("Due yesterday", "Due 3 days ago"), no red label, no banner, no alert on expiry, the Expired count badge is a list badge only (subject to B-2 and S-1).
- R6 "nothing relies on colour alone": Firm and Soft are text, done state changes the symbol shape, sprint badges are text, selection uses checkmarks. No colour-only cues were found.
- Anti-goals: no alarms, streaks, points, confetti or celebration screens are in the flow. "Everything in this sprint is done." and "All suggestions handled." are plain.
