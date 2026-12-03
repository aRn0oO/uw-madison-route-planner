---
name: scope-phase
description: Turns one or more design docs or feature lists (or detailed specs, if they exist yet) into a single phased development plan — orders their features by dependency (including across specs) so nothing gets built twice, then assigns developers to each phase based on their skills while keeping them out of each other's files. Use whenever the user wants to split specs between developers, plan who builds what, sequence features, combine several planned features into one roadmap, or asks "what order should we build this in" — even if they don't say "phase".
---

# Scope Phase

An interactive planning session. It takes one or more design docs or feature lists, each with
one or more features, and produces a single plan in `development_plan.md`: serial **phases**,
each a discrete block of work, with developers assigned to features inside each phase. Phases
are ordered by dependency, not by time — there are no dates or estimates in the output, because
the point is *what can safely happen in parallel*, not how long it takes.

Use it early, before detailed specs are written: the plan shows which specs to write first and
who should write them. In the steps below, **spec** means any of these inputs — a design doc, a
list of features, or a detailed spec.

## Steps

### 1. Gather inputs

**The specs.** Use the paths the user gave — one or several — or a feature list pasted into
the conversation. Otherwise look for candidates
(Markdown files with names like `design*`, `spec*`, `rfc*` or `features*`, often under `docs/`)
and ask which to include; with four or fewer, use `AskUserQuestion` with `multiSelect: true`.
If a doc describes no identifiable feature — only a problem statement, say — tell the user it
isn't ready to be phased and leave it out (stop only if nothing is left).

**Priority (multiple specs only).** Ask whether any spec has to be finished first — a deadline,
a demo, a dependency outside this repo. If not, order purely by dependencies.

**The team.** Ask, in one message:
- How many developers?
- Each developer's name (or a label like "Dev A") and any strengths or preferences — e.g.
  backend/Python, React, database, LLM integration, "new to the codebase", "owns the admin UI".

Skills are optional. If the user skips them, assign by keeping each developer in one area of
the codebase, so they build up context instead of hopping between stacks.

### 2. Break the specs into features

List every feature each spec describes. Give each spec a short prefix (`AUTH` for a login
spec, `SRCH` for a search spec) and number features within it (`AUTH-1`, `AUTH-2`), so every
row in the plan traces back to its source.

If a spec suggests its own phasing or order, treat that as evidence about its dependencies, not
as the answer — its author wasn't planning around the other specs or this team. A good feature
here is the smallest unit one developer can build and verify on its own branch. If the spec's
own sections are too big (one section spans the database, the API *and* three frontends), split
them at the layer boundaries; if they're too small (one line of schema change), fold them into
the feature that needs them.

For each feature, record:
- **What it delivers** — one sentence
- **Files it touches** — see step 3
- **What it depends on** — see step 4

### 3. Map features to files

Predict which files each feature will create or modify. In order of trust:

1. A "Files touched" section in the spec, if it has one — then verify each path exists (or is
   marked as new).
2. The spec's section headings, which often name the file (`### 4.2 Model — src/models/user.py`).
3. The context hierarchy — any nested `CLAUDE.md` / `README.md` files in the directories — to
   find where a kind of change lives. Load only the directories the spec touches.
4. `grep` for the functions, routes, events and types the spec names, to find callers that
   will have to change too. The spec's author often misses these.

A short feature list names no files, so start from step 3 or 4 and expect most predictions to
be inferred.

Mark each prediction **confirmed** (you found the code) or **inferred** (you're guessing from
naming or structure). The overlap warnings in step 7 are only as good as this map, so be
honest about which is which.

### 4. Find the dependencies

Feature B depends on A if B can't be built — or can't be built *without rework* — until A
exists. Look for:

- **Data before logic before UI.** Migrations and models → schemas → services → API routes →
  client code (API clients, shared types) → pages and components. Adapt the layers to the
  project's stack.
- **Infrastructure before its callers.** A new service (a database, a queue, a model server)
  must be running before the code that calls it can be verified.
- **Contracts before consumers.** An API response shape or shared type must be settled before
  anyone codes against it, or both sides get rewritten.
- **Shared helpers before their users.** If two features need the same new utility, it goes
  first, in its own feature — otherwise each developer writes their own copy.
- **Explicit ordering in the spec** ("after X lands…", "requires…").

Distinguish **hard** dependencies (B literally won't run without A) from **soft** ones (B could
start against a stub or an agreed interface). A soft dependency can be broken to gain
parallelism: agree the contract up front, then build both sides at once. Only do that when the
contract is simple and stable — otherwise the rewrite you avoided comes back as integration
churn.

If you find a cycle, a feature is too big. Split it so the cycle breaks, and say what you split.

### 5. Reconcile across specs (multiple specs only)

Specs are usually written independently, each against the codebase as it was then. Compare them
pairwise and sort what you find into four kinds — each has a different fix:

- **Duplicate work** — both specs add the same column, helper, endpoint or migration (two specs
  that each say "add `users.last_login_at`, migration `002`"). Merge them into one feature,
  owned once, that both specs' features depend on. Check the two versions actually agree — same
  type, nullability, name — before merging.
- **Contradictions** — the specs change the same function, contract or behaviour in
  incompatible ways (one makes a field required, the other removes it). Scheduling can't fix
  this. List each contradiction and ask the user to decide before continuing.
- **Cross-spec dependencies** — a feature in one spec needs something another spec builds. Add
  the edge to the dependency graph like any other.
- **Stale assumptions** — a spec describes "the current code" (line numbers, existing function
  signatures, which file something lives in) that another spec will change first. Flag the
  affected sections so the developer rereads the code rather than trusting the spec.

**Migration numbers** are the most common collision: specs written separately all claim the next
free number. Renumber them in the plan in the order they'll land, and say which spec's filename
changes.

### 6. Order into phases

Topologically sort the features. A phase is a set of features whose dependencies are all in
earlier phases, so everything within a phase can be built at the same time. Then adjust:

- **Fewer, fuller phases are better** — each phase boundary is a point where everyone waits for
  the slowest feature. Pull a feature forward if all its dependencies allow it.
- **Don't put more parallel features in a phase than there are developers.** Move the extra
  ones to the next phase, preferring to move features that nothing else depends on.
- **Foundations go first even when small.** A two-line shared change that unblocks four
  features is worth its own early phase.
- **Keep each spec together where it's free to.** Interleaving specs maximises parallelism, but
  it means no spec is complete until late. When two orderings are otherwise equal, prefer the
  one that finishes a whole spec sooner — a finished spec can be tested and demoed. Respect any
  priority the user gave, even at some cost in parallelism, and say what it cost.

### 7. Assign developers and check for overlap

Within each phase, give each feature one owner. Balance by:
1. **Skills** — match stated strengths to the feature's layer.
2. **Continuity** — a developer who built a dependency in phase N is the natural owner of the
   feature that extends it in phase N+1.
3. **File separation** — two features in the same phase that touch the same file are a merge
   conflict waiting to happen. First try reassigning so one developer owns both; then try
   moving one to another phase; only if neither works, keep them parallel and warn.

A developer can be idle in a phase — say so rather than inventing busywork. Suggest what they
could do instead (review, tests, the next phase's contract).

**Overlap warnings.** For every file touched by more than one developer *in the same phase*,
emit a warning naming the file, the developers, the features, and what each is changing in it.
Rate each:
- **High** — both edit the same function, class, component, or config block
- **Medium** — same file, different regions (git usually merges it, but the result still needs
  a look)
- **Low** — both append to a list-like file: an index or registry, an `__init__.py`, a route
  table

Files touched by different developers in *different* phases aren't conflicts — the later
developer starts from the merged result — so don't warn about those.

**Common hotspots.** Look for these in the project, and check its `CLAUDE.md` for any
hotspots it names:
- **Sequentially numbered migrations** — for example Alembic revisions with hand-set IDs
  (`revision = "002"`), Django's `0002_*.py`, or Flyway's `V2__*.sql`. Two developers adding
  migrations in the same phase will both take the next number, and the migration tool may
  refuse to load the result. Always rate this **High**. Put all of a phase's schema changes in
  one feature, or name one developer the migration owner for that phase.
- **Shared registries** — package `__init__.py` files, the file where routes or plugins are
  registered, and dependency manifests (`requirements.txt`, `package.json`, lockfiles) — are
  small files many features append to.
- **Service and environment config** — `docker-compose.yml`, `.env.example` or
  `.env.template`, CI config. Two developers adding services in the same phase is at least
  **Medium**.

### 8. Self-critique

Before presenting the plan, check it:
- Is any phase serial just because you didn't look for a contract that would split it?
- Is any developer's load in a phase clearly heavier than the others', leaving the rest waiting?
- Did any overlap warning survive that reassignment could remove?
- Which inferred file predictions, if wrong, would create an unflagged conflict?
- With several specs: is any spec split across more phases than its dependencies force? Did two
  specs quietly describe the same change in different words, so it wasn't merged?

Fix what you can; record the rest in the plan's Risks section.

### 9. Write `development_plan.md`

Write the result to `development_plan.md` at the repo root. If that file already exists, ask
the user first whether to replace it or write to a different name (for example
`development_plan-2.md`). Each run is a fresh plan built from the specs it was given, so don't
merge with the old file.

Then give a short summary in the conversation — number of phases, who does what in phase 1, and
any High overlap warnings or unresolved contradictions — and point to the file for the rest.
Use this structure:

```markdown
# Development Plan

Source specs:
- `AUTH` — `<path>`
- `SRCH` — `<path>`
Team: <Dev A (skills)>, <Dev B (skills)>, …
Priority: <what the user said, or "none — dependency order">

## Features
| ID | Feature | Layer(s) | Depends on |
|----|---------|----------|------------|
| AUTH-1 | … | backend: models, migrations | — |
| AUTH-2 | … | backend: services, routes | AUTH-1 (hard) |
| SRCH-3 | … | frontend: search page | AUTH-2 (hard, cross-spec) |

## Cross-spec reconciliation
<only with multiple specs: duplicates merged, contradictions and how the user resolved them,
stale assumptions, renumbered migrations — or "none found">

## Dependency graph
<a mermaid `graph TD` of features and their dependencies; mark soft ones as dotted>

## Phase 1 — <short name for what this phase establishes>
**Goal:** what exists when this phase is merged.

| Developer | Feature | Files (C = confirmed, I = inferred) |
|-----------|---------|-------------------------------------|
| Dev A | AUTH-1 … | `src/models/user.py` (C), … |
| Dev B | — idle: <suggestion> | |

**Overlap warnings:** none / <file — devs — what each changes — High/Medium/Low>
**Exit criteria:** what has to be merged and working before Phase 2 starts.
**Specs complete:** <any spec whose last feature lands in this phase, or omit>

## Phase 2 — …

## Risks and assumptions
- Inferred file predictions that would change the plan if wrong
- Soft dependencies broken for parallelism, and the contract each relies on
- Anything in a spec that was ambiguous, and how you read it
```

Each phase's exit criteria matter most: they're the handoff point, and "merged to the shared
branch" is usually the right bar, so the next phase starts from real code rather than
everyone's local branches.

## Rules

- This is planning, not building: read code to understand it, but never change source files.
  The only file the skill writes is the plan.
- Never overwrite an existing `development_plan.md` without asking the user first.
- Never resolve a contradiction between specs silently. Ask the user, because the losing spec's
  remaining features may be built on it.
- Never put dates, durations or estimates in the plan.
- Always mark each file prediction as confirmed or inferred.
- Don't paste the whole plan into the conversation; summarize and point to the file.

## Example

**Request:** "Here are `docs/design-auth.md` and `docs/design-search.md`. Three of us: Ana
(backend), Ben (React), Cy (new to the codebase). What order should we build this in?"

**Result:** Claude asks whether either spec must finish first, then finds that both specs add
migration `002` and that search results depend on the auth spec's user model. It writes a
three-phase `development_plan.md`: phase 1 has Ana on the merged schema change and Ben on the
shared API types, with Cy idle and reviewing; phase 2 runs auth and search services in parallel.
In the conversation it reports the phase count, the phase 1 assignments, and one High warning:
in phase 2, Ana and Cy both change the same query function in `src/services/user.py`.
