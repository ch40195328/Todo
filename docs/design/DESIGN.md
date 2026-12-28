# DESIGN.md — TodoSprint

Status: Approved

The feel and UX principles for V1. They serve the vision principles: suggest don't command, fewer better prompts, capture in seconds.

## Feel
- **Calm and quiet.** Muted, spacious, little colour. The app lowers the noise of a long list; it never adds to it.
- **Sprint first.** The app opens on My Sprint, so "what am I doing now" is always the first thing seen.
- **Native.** It looks and behaves like iOS 26: system components, Liquid Glass materials and the system accent colour.
- **Effortless capture.** Adding a task is one focused field with sensible defaults already filled in.
- **Neutral about the past.** Missed deadlines are housekeeping, not blame.

## Rules
1. The app opens on My Sprint. My Buckets is reachable in one tap.
2. Adding a task: the title field is focused when the sheet opens, and effort, deadline type and bucket are shown as chips that are already defaulted. Saving takes at most 2 taps after the sheet opens, not counting typing.
3. Every sprint action (create a task, done, carry, send back to bucket) takes at most 2 taps from My Sprint.
4. UI uses standard iOS 26 components. No custom control replaces a system one that does the same job. The only custom visual elements are sprint-specific ones, drawn with system materials and colours. Two exceptions, both built only from system glass, type and buttons: the undo toast, because it must work above sheets and when a screen closes; and the short confirmation bar shown after extending an expired task.
5. Expired tasks are worded neutrally ("Due 3 days ago"), in plain text. They never use red, a banner, an alert or a modal.
6. Accessibility, checked in tests:
   - all Dynamic Type sizes, including accessibility sizes, without truncating task titles;
   - every flow completable with VoiceOver alone, every control labelled;
   - touch targets of at least 44pt;
   - Reduce Motion and Increase Contrast respected;
   - nothing relies on colour alone.

## Anti-goals
The app must never feel like:
- **A nagging reminder app:** no alarms, guilt, streaks or red badges.
- **A work project board:** no dense tables, no dashboards, no jargon beyond sprint, bucket and task.
- **A game:** no confetti, points or celebration screens.
- **A form to fill in:** no required fields beyond the title.
- **A custom design system:** it should feel like part of iOS, not its own world.
