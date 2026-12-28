# SmartToDo

SmartToDo (the concept calls the product TodoSoon) is an iOS app (Swift, SwiftUI). The user is the product owner and final decision-maker.

**One-liner:** keep every task in a bucket, pull what matters into a sprint, and the app makes sure nothing ends without you noticing.

## Current phase: ARCHITECTURE & TECHNICAL DESIGN
- Vision, V1 scope and the five feature specs (FSDs) are Approved. Discovery is complete and no questions are open.
- Work in this phase is design documents in `docs/arch/`, derived from the approved FSDs. Architecture docs start as `Status: Draft`.
- **Do not write any app code yet.** Wait for the product owner to open the build phase.
- Do not change scope or behavior in approved documents. Raise a change as a question and let the product owner decide.

## Documents
- `docs/DECISIONS.md`: every decision (date, decision, reason). Entries are tagged *(concept)*, *(interview)* or *(delegated)*. Where documents disagree, `DECISIONS.md` wins.
- `docs/vision/VISION.md`: vision, audience, principles.
- `docs/roadmap/V1.md`: V1 scope and building blocks.
- `docs/fsd/`: one functional spec per V1 feature, with numbered acceptance criteria (AC-n, Given/When/Then): `buckets-and-tasks.md`, `sprints.md`, `sprint-planning.md`, `sprint-check.md`, `expired-bucket.md`.
- `docs/arch/`: architecture and technical design documents (how the app is built).
- `docs/OPEN_QUESTIONS.md`: questions not yet decided (currently none).
- `docs/PROPOSED_ANSWERS.md`: history only; superseded by `DECISIONS.md`.
- A document is final only when the product owner marks it `Status: Approved`. **Never set that status yourself.** New documents start as `Status: Draft`.
- Record every new decision in `docs/DECISIONS.md` with the date and reason. Only record a decision as made when the product owner made it or explicitly delegated it; tag delegated ones *(delegated)*.

## Product model (use these exact terms)
- **Task** (also called ticket): effort 1-10 (1 point is about 1 hour, shown as hours), deadline type Firm / Soft / none (Someday), lives in one bucket. No priority in V1.
- **Bucket:** a logical grouping only; it never expires and does not affect scheduling. The system **Expired bucket** gathers tasks whose deadline passed; it cannot be renamed or deleted and is shown only when non-empty.
- **Sprint:** fixed length (1-4 whole weeks, default 2), back to back, one active at a time, a view across buckets. The sprint itself is the bandwidth: no capacity limit and no priority in V1.
- **Sprint check** and **sprint planning** run as one "Wrap up this sprint" flow, offered from the check day.
- Views: My Sprint and My Buckets.

## V1 features (the cut line)
1. Buckets and tasks
2. Sprints
3. Sprint planning
4. Sprint check
5. Expired bucket

Deferred to V2: iCloud sync, push notifications (V1 prompts are in-app only), and everything on the vision doc's "Later" list.

## Design principles
1. Suggest, don't command. Every prompt is optional.
2. Fewer, better prompts.
3. Adding a task takes seconds.
4. Respect deadlines: nothing with a deadline ends without being brought up.
5. The user picks what goes into a sprint.

## Working style
- Keep responses short.
- Ask one question at a time, with options and a recommendation when useful.
- FSDs describe what the app does, never how it is built. How it is built belongs only in `docs/arch/`.
- Specs are written by the `functional-analyst` agent (`.claude/agents/functional-analyst.md`) from approved docs. Run feature specs one at a time, not in parallel.
- Commit and push only when asked. The repo is `ch40195328/Todo` on GitHub (remote `origin`, SSH).
