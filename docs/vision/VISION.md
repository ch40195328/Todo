# SmartToDo Vision

Status: Approved

Source: product concept provided by the product owner (2026-12-24). The app is named TodoSoon in the concept.

## One-liner
Keep every todo in a bucket, pull what matters into a sprint, and TodoSprint makes sure nothing ends without you noticing.

## Problem
Personal todo lists grow endlessly. Everything sits in one place with no sense of "what am I doing now" versus "what can wait". Deadlines slip because nothing brings them up at the right moment, and alarm-style reminders get ignored. Work teams solved this with sprints, but personal todo apps don't offer them.

The problem that hurts most (decided 2026-12-24): the list grows endlessly, with no sense of "now" versus "later".

## Idea
1. **Capture:** Add any task, with a deadline (or none) and an effort, into any bucket.
2. **Commit:** Work in fixed-length sprints (set at onboarding, 2 weeks suggested). Pull any task from any bucket into a sprint.
3. **Stay on track:** Before a sprint, the app suggests tasks whose deadlines fall within it. Near the end, it surfaces what is unfinished. Tasks past their deadline are collected in one place to extend or delete.

"Soon" as in "coming soon": not everything has to be now, but nothing is forgotten.

## Who it's for
- **V1 focus (decided 2026-12-24):** a busy professional who already understands sprints.
- Later: the over-reminded, and the planner tired of planning.
- Not for (V1): teams, shared lists, project management.

## Design principles
1. Suggest, don't command. Every prompt is optional.
2. Fewer, better prompts. An ignored prompt is worse than none.
3. Adding a task takes seconds. Sensible defaults, easy to change.
4. Respect deadlines. Nothing with a deadline ends without being brought up, at planning or in the Expired bucket.
5. The user picks what goes into a sprint. The app helps; it never decides.

## Later (vision)
- Day-level nudges: suggesting tasks on lighter days within a sprint
- Events (fixed-time items) that make days busier
- Calendar integration
- Notifications for expired tasks
- Periodic review of someday tasks
- Priority
- Recurring tasks
- Learning from the user's habits
- Sharing
