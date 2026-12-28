# Review: APP-FLOW.md, AC coverage

Reviewed: `docs/design/ux/APP-FLOW.md` (Draft) against the five FSDs and `docs/DECISIONS.md`. Scope: AC coverage and contradictions only. The coverage table in section 5 was not trusted; each AC was checked against the screens, states and copy in sections 1 to 4.

Result: 210 of 210 ACs are mapped, as the table claims. Most mappings hold. The findings below are the ones that do not hold or rest on something the flow does not define. References like "S-03b" are APP-FLOW screen ids; "5.3" etc. are table sections.

## Blocking

### B1. Undo toast replacement breaks the 6-second undo (BT AC-32, BT AC-27, BT AC-33, EX AC-12, EX AC-41, EX AC-42, SC AC-42, PL AC-23)
- Flow, O-1: "One toast at a time; a new one replaces the old, and the old action is kept."
- BT AC-32: "it stays visible for 6 seconds; when the user taps undo within that time, then the task is restored".
- If the user deletes or marks done two expired tasks, or two tasks, within 6 seconds, the first undo is gone before its 6 seconds end. This is the normal way to clear Expired.
- It also collides with O-2 (1.3, D-4 A: the offer sits "in the toast slot"). Saving a task with a deadline replaces an earlier delete's undo.
- Not covered: the table rows for BT AC-27, AC-32, EX AC-12 and AC-41 cite O-1 as satisfying them, but O-1's own rule defeats them.

### B2. PL AC-27 is not covered by specified behavior; PL AC-34 is cited for the wrong mode (PL AC-27, PL AC-34, PL AC-1)
- Table 5.3: PL AC-27 is "S-02 'Plan this sprint' card days 1–2; S-03b in this-sprint mode (P-1)". PL AC-34 is "S-03b filter excludes current-sprint deadlines".
- The "Plan this sprint" card exists only as proposal P-1 (section 8). PL 3.1 defines the card only up to the end of the previous sprint (the flow admits this in 6.1 item 4).
- "This-sprint mode" is never specified. S-03b has:
  - the range line "Sun 13 Jan – Sat 26 Jan" (next sprint)
  - the section "Due in the next sprint"
  - the total "Next sprint: 6h"
  - the toast "Added to next sprint"
- In this-sprint mode the target sprint is the now-active one. PL AC-27 says "tasks accepted go into the now-active sprint", and the suggestion filter must then use that sprint's dates.
- The cited filter for PL AC-34 ("excludes current-sprint deadlines") is exactly the set to suggest in that mode. The flow does not reconcile the two.
- The More menu entry "Plan next sprint" on days 1 and 2 is also ambiguous: next relative to which sprint?
- Result: PL AC-27 has no concrete screen, filter, copy or toast. Section 5 says "Pass 2 result: all 210 ACs ... map", which overstates this.

## Should fix

### S1. S-03b never states the suggestion filter that eight ACs are mapped to (PL AC-1, AC-2, AC-3, AC-4, AC-10, AC-26, AC-31, AC-34)
- The table cites "S-03b suggestion filter" or "filter excludes ..." for each.
- S-03b (section 3) lists only the section title "Due in the next sprint" and the ordering. The rules are not written anywhere in the flow:
  - Firm or Soft only
  - not done
  - not in a sprint
  - not Expired
  - last day inclusive
  - next sprint only
- The mapping cannot be checked against the document. Add the filter, or cite the FSD section (PL 3.2) explicitly as the screen's data rule.

### S2. Wrap-up card lifecycle has gaps (SC AC-1, SC AC-14, SC AC-15, SC AC-24, SC AC-41, PL AC-32, PL 3.1)
- 4.3 diagram: "Hidden --> Hidden: check day, nothing unfinished, no suggestions" has no exit.
  - Decision 49 says the card appears "when the check or planning has something to show".
  - If a task is added on or after the check day, nothing brings the card in. The flow never says whether it appears.
  - It is also not stated whether the card disappears or stays when "FullWrap" has everything handled elsewhere and no suggestions remain (compare P-8).
- The flow contradicts itself on reopening.
  - S-03 says "Starts on S-03a when something is unfinished, otherwise on S-03b".
  - Flow 4.3 sends "Anything unfinished? No" to planning.
  - S-03a nonetheless lists the state "Reopened with nothing unfinished: 'Nothing needs a decision.'" (SC 3.7). That state is unreachable from the card.
- After everything is decided, the compact card ("reopens the check", SC AC-41, SC AC-14) opens planning instead. The check's "complete" screen (SC AC-24) shows only right after the last decision.

### S3. Toast placement inside the wrap-up sheet is undefined (PL AC-23, SC AC-42, SC AC-36)
- O-1 is "above the bottom bar". S-03a and S-03b are sheets with their own bottom toolbar ("Next: plan next sprint").
- PL AC-23 needs the "Added to next sprint" toast and Undo while S-03b is on screen.
- SC AC-42 is mapped to "O-1 undo while S-03a open; list restores". A toast raised before the sheet opened sits behind the sheet. The flow does not say it is still reachable. No other path to delete a task exists while the sheet is open.
- Specify where the toast is hosted in a sheet and how it avoids the bottom toolbar.

### S4. BT AC-17 first-launch My Buckets lacks the invitation (BT AC-17, BT 3.3)
- BT AC-17: "when they open My Buckets, then an 'Inbox' bucket is shown, with an empty state inviting a first task."
- S-07 first launch: "the Inbox row only". The table cites "S-07 first launch: Inbox; S-08 Inbox empty state".
- The When is "open My Buckets", not "open the Inbox". S-07 needs the invitation, or the table must say it is satisfied one tap deeper (a deviation from BT 3.3, "My Buckets shows it, empty, with an invitation").

### S5. D-4 option B is not workable for Extend, contrary to the "works with either option" claim (BT AC-39, EX 3.6, SP AC-50)
- The intro says the flow "works with either option". With D-4 B ("Add to this sprint" toggle inside the editor), the Extend sheet (S-11) has no editor. Extend then has no home for the offer.
- 4.4 routes the offer through O-2 after Extend. Under B, S-11 would need its own toggle or the offer would be lost. The flow does not say which.

### S6. "Done" on Next sprint rows is offered but undefined (SP AC-24, BT AC-28, SP AC-33)
- S-02: "Next sprint rows have the same actions", which includes the done button. The behavior is "undefined in the FSDs (P-2)".
- The flow ships a control with no defined result in both S-02 and S-08 (a task with a "Next sprint" badge in a bucket).
- BT AC-28 ("no longer appears in its bucket") and SP AC-24 ("task in the sprint ... moves to the Done section") are not satisfied for these rows until P-2 is picked.
- At minimum, the flow should say which rows show the control until the owner decides.

### S7. EX AC-10 copy does not tell the user the rule (EX AC-10)
- EX AC-10: "the user is told the date must be today or later."
- S-11 footer: "New dates start from today." and "A past date cannot be picked; the footer states the rule".
- The footer does not say "today or later". With a range-limited picker the user may never attempt a past date, so "told" is satisfied only by a static line that omits the rule.

### S8. Planning copy for this-sprint mode and toasts not defined (PL AC-27, PL AC-23)
- This overlaps B2. Specifically, the toast copy "Added to next sprint" and the total "Next sprint: 6h" are fixed strings. They would be wrong on days 1 and 2 for the active sprint.

## Nit

- **S-02 Done section vs D-8 A (SP AC-31, SC AC-34).** S-02 says tapping a Done row un-does it. D-8 A, the first-listed option, says the row body opens details and only the checkmark un-does. Both are marked as the owner's choice, but the S-02 text should not read as decided.
- **S-02 state gap (SP AC-18, SP 3.7).** "This sprint" empty while "Next sprint" or "Done" is non-empty has no stated layout. The "Everything in this sprint is done." state covers only the all-done case.
- **S-07 vs O-4 task counts (BT AC-4, EX AC-32).** S-07 rows show "open tasks". O-4 counts tasks "including any in your sprint or in Expired". The row number may therefore differ from the dialog's number, and done tasks in the sprint's Done section are not addressed. State what each counts.
- **O-5 copy for non-text actions (EX 3.11, BT 3.5).** "Your changes are still here. Try again." is wrong for swipe Delete, Done, Skip or Add, which have no typed text. EX 3.11 says only that the task stays as it was.
- **1.3 vs O-2 (D-4 A).** 1.3 says the undo toast "is the only custom transient element". D-4 A adds a second one in the same slot.
- **O-3 "Cancel" (BT AC-38, SP AC-43).** The dialog has three buttons. This is the standard cancel, not a choice, but a reviewer reading "exactly two choices" may flag it. A one-line note would close it.
- **D-6 B vs SC AC-28.** Option B hides the three choices behind a menu. It is defensible, but the flow cites only rule 3 as its con. SC AC-28 "shown equally" is also weakened.
- **Additions not in any FSD (S-04, S-05).** `.searchable` in the picker and "New bucket…" in the bucket chip menu are not specified by an FSD or decision. How "New bucket…" works (nested sheet?) is not described. Confirm they are intended, or drop them.
- **BT AC-9 date default.** S-05 says the date picker opens for Firm or Soft with no date. It does not say whether the picker preselects a date (for example today), which would make "no date" unreachable.
- **EX AC-25.** "The app never preselects a suggested date" sits with a graphical DatePicker, which must show some date. Say what it shows initially.
- **2.1 step 7 and 1st launch.** "Nothing is saved" (SP AC-4) conflicts with step 1, which creates Inbox before S-01. Say Inbox is created once (BT AC-31) and not on each pre-onboarding launch.
- **S-06 save semantics (SP AC-8).** "Toolbar Done" plus a "save error" state does not say whether a length change saves on selection or on Done. The AC says "when they confirm the change".
- **Example dates.** The weekday for "10 Jan" varies between examples (Sat in S-01, Fri in rows, Thu in S-11), and "Sat 12 Jan" is used elsewhere. They are labelled examples, but a consistent calendar would help.
- **Table granularity.** Many ACs are mapped to "Global" or "Global persistence" with no screen (for example BT AC-16, BT AC-19, EX AC-13, EX AC-14, EX AC-18). This is acceptable for non-UI logic, but those ACs are not shown to be satisfied by the flow, only unviolated.
- **S-03a "Complete" buttons (SC AC-24).** The text says the button is "Plan next sprint" or "Done" without the rule for which.

## Checked and found consistent

- All ids BT 1–40, SP 1–51, PL 1–35, SC 1–42 and EX 1–42 exist in the table. The total of 210 is correct.
- Check day rule min(ceil(0.9 × days), days − 1) gives 6, 13, 19 and 26. Correct against SC AC-38 and PL AC-33.
- Neutral expired wording follows the later DECISIONS entry. DECISIONS row 41's colour and "Overdue" are correctly not used.
- DECISIONS row 53 (the offer only for a newly set or changed deadline, not repeated) is applied. BT AC-39 is still worded more broadly, and the flow notes this (P-4).
- No planning offer after onboarding (SP AC-46, PL AC-29, DECISIONS row 47) is honoured.
- No red, no banner, no notification and no permission appear in the flow, except the system delete swipe, which is noted.
- No "accept all", no "carry all" and no create-task action in planning. The picker is the only multi-select.
