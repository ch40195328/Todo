# Workflow

How TodoSprint V1 is built: small, owner-gated iterations. Plan of record: 20 iterations (0 to 19), listed in `docs/iterations/PLAN.md`.

## Branches
- `main`: stable, promoted only by the owner.
- `dev`: integration branch, checked out in the owner's working copy. It changes only at the end of an iteration.
- `feature/iNN-<name>`: one per iteration, built by a `developer` agent in its own git worktree. Never touches `dev` or `main`.

## One iteration (TDD, two agents)
1. The owner approves the iteration's scope.
2. The lead creates the iteration branch `feature/iNN-<name>` and commits the interface stubs (types and protocol signatures from the TSD, bodies `fatalError`), so everyone compiles against the same interfaces.
3. In parallel, two agents on two branches cut from that commit:
   - `test-engineer` on `feature/iNN-<name>-tests` writes the tests from the FSD ACs. It never reads the implementation.
   - `developer` on `feature/iNN-<name>-impl` writes the production code. It never edits the tests.
4. The lead merges both into `feature/iNN-<name>` and runs `scripts/verify.sh`. A failing test is triaged: wrong test goes back to the test-engineer, wrong code goes back to the developer. One fix round only.
5. In parallel: `architect` (review mode) writes `docs/reviews/<branch>.md`; `flow-reviewer` writes `docs/reviews/<branch>-flow.md`. One fix round for Blocking findings. If a gate still fails, the lead stops and tells the owner.
6. Gate: zero warnings; all tests green; every in-scope AC mapped to a named test; both reviews APPROVE; no Approved document edited; no pending ADR.
7. The lead merges `--no-ff` into `dev`, re-runs `scripts/verify.sh`, writes `docs/iterations/iteration-NN.md` and stops.
8. The owner runs `dev`, reads the diff (`git diff dev~1 dev`), and comments. Comments become a fix pass before the next iteration.

## Iteration report template (`docs/iterations/iteration-NN.md`)
- Merge commit and branch.
- Files added or changed, one line each.
- Key code excerpts.
- How to run it; what to try.
- ACs covered (test names); ACs in scope not covered, and why.
- Deviations from the TSD or UX spec.
- Review results (links to both review files).

## Agent rules
- Own folders only: `Features/<Feature>/`, `Domain/CoreInteractor/CoreInteractor+<Feature>.swift`, the feature's policies, managers and tests. Shared files (`CoreInteractor.swift`, composition root, shared entities, `Fakes/`) change only on a small `feature/shared-<topic>` branch merged first.
- ADR-required case (PATTERNS.md section 11) or any change of approved behavior: stop and write it up.
- The developer writes production code only; the test-engineer writes tests only. Never delete, edit or weaken the other's work to make a gate pass.
- Never edit an Approved document. Never set Approved.
- The project is folder-based: new files need no Xcode project edits. Do not edit the project file.
