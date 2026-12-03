---
name: test-merge
description: Dry-run merging a recently updated remote branch into the current branch on a throwaway merge-<branch> branch, to keep up with teammates in a fast-moving repo; shows any conflicts with clearly labelled ours/theirs markers, advises on resolving them, then returns the user to their own branch
disable-model-invocation: true
---

# Test Merge

Helps the user keep their branch current in a fast-moving repo: it tries merging what other
developers have recently pushed into the user's branch, on a temporary branch, so they can see
whether it merges cleanly without risking their real work. The user's own branch
is never modified — every merge commit, conflict and resolution lives on `merge-<branch>`.

The user makes the decisions here — which branch, fix or abort, keep or delete. Ask at each
decision point below rather than guessing, because the point of a test merge is that nothing
happens they didn't choose.

Git in this environment can't open an interactive editor, so pass `--no-edit` to `git merge`
and `git commit` — otherwise the command hangs waiting for an editor that never appears.

## 1. Pre-flight checks

Run `git status` and `git branch --show-current`, and remember the current branch as
`<original>`. Stop and tell the user if any of these are true:

- **A merge, rebase or cherry-pick is already in progress** — a second one would tangle with it.
- **HEAD is detached** — there's no branch to return to afterwards.
- **There are uncommitted changes** (staged, unstaged, or untracked files the merge could
  overwrite). They would be carried onto the temp branch and mixed into the merge result.
  Offer to `git stash push -u -m "test-merge: <original>"` and restore it at the end, or let
  the user commit first. Don't stash without asking.

## 2. Fetch and pick a branch

```bash
git fetch --all --prune
git for-each-ref --sort=-committerdate \
  --format='%(symref)|%(refname:short)|%(committerdate:relative)|%(authorname)|%(subject)' refs/remotes \
  | awk -F'|' '$1 == ""' | cut -d'|' -f2-
```

The `awk` drops symbolic refs like `origin/HEAD`, which `refname:short` abbreviates to a bare
`origin` that's easy to mistake for a branch.

Offer **remote-tracking branches only** — the goal is to pull in what teammates have pushed,
and a local branch may be stale or be the user's own work in progress. Drop remote `merge-*`
branches, and the remote copy of `<original>` unless it has commits the user doesn't (`git
rev-list --count <original>..origin/<original>` > 0 — a teammate pushed to the same branch).
Always merge the remote ref itself (`origin/feat/x`), never a local branch of the same name.

Find the default branch with `git symbolic-ref --short refs/remotes/origin/HEAD` (e.g.
`origin/main`). If that ref isn't set, run `git remote set-head origin --auto` and retry; if
that fails too, use `origin/main` or `origin/master`, whichever exists.

Ask with `AskUserQuestion`. The first option is always the default branch, since it's what the
user most often needs to catch up with. The other three are the three most recently updated
remaining branches. Label each option with the branch name, and describe it with its last
commit age, author and subject. The one exception: if `<original>` is itself the default branch
and the remote copy has nothing new, it was already dropped above, so offer the four most recent
branches instead.

`AskUserQuestion`'s built-in "Other" lets the user type any branch name; resolve it against the
remotes first (`feat/x` → `origin/feat/x`). If nothing matches, show close matches and ask
again.

## 3. Create the temp branch and merge

Derive `<name>` from the chosen branch by stripping a leading remote prefix (`origin/feat/x`
→ `feat/x`). The temp branch is `merge-<name>`.

If `merge-<name>` already exists, ask whether to delete it and start fresh or cancel — it may
hold a resolution from an earlier run that the user wants to keep.

```bash
git switch -c merge-<name> <original>
git merge --no-ff --no-edit <chosen-branch>
```

`--no-ff` means there's always a merge commit to look at, even when a fast-forward was possible.

## 4a. Clean merge

Summarise what came in: `git diff --stat <original>...merge-<name>` and the number of commits
merged. Then go to **step 5**.

## 4b. Conflicts

List the conflicted files with `git diff --name-only --diff-filter=U`, then show them with
the bundled script (path relative to this skill's directory):

```bash
bash scripts/show-conflicts.sh "<original> (your branch)" "<chosen-branch>" 3
```

It prints each conflict block with relabelled markers — `<<<<<<< OURS: …`,
`||||||| BASE: common ancestor`, `=======`, `>>>>>>> THEIRS: …` — and handles modify/delete,
add/add and binary conflicts. Show its output to the user in a fenced block. If it's very long,
show the first few files in full and summarise the rest.

Spell out once, plainly: **ours** is `<original>` (the user's branch); **theirs** is the
branch being merged in. The files on disk still use git's default labels — `<<<<<<< HEAD`
means ours, `>>>>>>> <chosen-branch>` means theirs — so mention that too if the user will be
editing them.

### Advice

For each conflict, compare the three versions — ours, base, and theirs — to explain *what each
side was trying to do*: if only one side changed a line relative to base, the other side's
version is usually just stale. Then recommend a concrete resolution: keep ours, keep theirs, or
a specific combination. Read the surrounding code, not just the conflict block, before
recommending anything: two changes that each compile on their own can break each other when
combined. Say how confident you are, and flag conflicts where the right answer depends on
intent only the user knows.

### Fix or abort

Ask the user (`AskUserQuestion`): **fix the conflicts** or **abort**.

- **Fix:** resolve the files as agreed — the user may want to edit some themselves, so ask.
  Check that no conflict markers remain (`git diff --check` and a grep for `^<<<<<<<` /
  `^>>>>>>>`), run any quick relevant checks (tests, lint) if the user wants, then
  `git add <files>` and `git commit --no-edit`. Go to **step 5**.
- **Abort:** `git merge --abort`, then go to **step 5**. The temp branch is now identical to
  `<original>`, so there is nothing on it worth keeping.

## 5. Return to the user's branch

Ask whether to switch back to `<original>` now. Before switching, and if the temp branch holds
a merge commit, ask whether to keep or delete `merge-<name>` — it's useful as a reference for
the real merge or to open a PR from, but otherwise it's clutter.

**Rescue stray commits first.** Hooks or tools can commit to whatever branch is checked out
while you wait on the user across turns — this repo's `Stop` hook commits `ai_log/` at the end
of every turn. Those commits aren't part of the test merge and would be lost with the temp
branch. List them with `git log --oneline <original>..merge-<name> --not <chosen-branch> --no-merges`
(after a fix, also ignore the resolution commit you made). If there are any, tell the user and,
after switching back, `git cherry-pick` them onto `<original>`.

```bash
git switch <original>
git cherry-pick <stray commits>  # only if there were any
git branch -D merge-<name>       # only if the user chose to delete it, or after an abort
git stash pop                    # only if you stashed in step 1
```

If `git stash pop` conflicts, stop and tell the user; the stash is still saved (`git stash list`).

Finish with a one-line summary: which branch was tested, clean or conflicted, what was
resolved, and which branch the user is on now.
