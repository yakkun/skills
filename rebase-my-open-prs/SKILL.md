---
name: rebase-my-open-prs
description: Rebase the user's own open pull requests in the current GitHub repository onto each PR's base branch (typically the default branch) and force-push the result. Use when the user asks to update, refresh, or rebase their open PRs, bring them up to date with the base branch, or resolve GitHub's "This branch is out of date" warning. Stops on rebase conflicts; never auto-resolves them.
compatibility: Requires git, the gh CLI (authenticated), and jq. Cross-repo (fork) PRs are skipped because the script needs push access to the head branch.
---

# rebase-my-open-prs

Bring the user's open pull requests in the current GitHub repository up to
date by rebasing each PR's branch onto its base branch and force-pushing.

## When to use

Trigger phrases:

- "rebase my open PRs"
- "update all my PRs against main"
- "this PR is out of date — sync it"
- "rebase #123 onto main and force-push"
- "bring my PRs up to date with the default branch"

## How to run

Activation of this skill is the user's authorization to force-push. Do
not pause to ask for confirmation again — invoke the script immediately
and report results after.

```bash
scripts/rebase.sh             # every open PR authored by the user
scripts/rebase.sh 123 456     # only the listed PR numbers
```

For each PR the script:

1. Resolves the PR's `headRefName` and `baseRefName` via `gh pr view`.
2. Runs `git fetch origin`.
3. Checks out the head branch from `origin/<head>` (local branch is
   reset to match the remote).
4. Runs `git rebase --empty=drop origin/<base>` with `rerere.enabled=true`
   and `rerere.autoupdate=true`. This means:
   - Commits that became no-ops because their changes are already in
     base are dropped automatically (`--empty=drop`).
   - Conflicts whose resolution the user has previously recorded for
     this repo are replayed automatically (`rerere`).
5. On success, runs `git push --force-with-lease origin <head>`.
6. On any remaining (real) conflict, runs `git rebase --abort` and
   records the failure. Real conflicts are NOT auto-resolved — taking
   one side blindly could change runtime behavior, which the user has
   explicitly excluded from "auto-resolvable".
7. Skips PRs that are cross-repository (fork) or already contain the
   base branch.
8. Restores the original `HEAD` before exiting (always, via `trap`).

## Workflow for the agent

1. **Run the script** straight away. Pass specific PR numbers only if
   the user named them; otherwise no args (= all of the user's open
   PRs in this repo).
2. **Summarize the outcome** using the script's `succeeded / skipped /
   failed` sections. Mention the reason for each non-success
   (`cross-repo`, `up-to-date`, `conflicts`, `push rejected`,
   `not found`, etc.).
3. **For conflicts**, suggest the user resolve manually:

   ```
   gh pr checkout <number>
   git fetch origin
   git rebase origin/<base>
   # resolve, git rebase --continue
   git push --force-with-lease
   ```

   Once the user resolves a conflict here, `rerere` records it, so
   the next run of this skill on the same conflict shape will succeed
   on its own.

## What NOT to do

- Do not attempt to auto-resolve content conflicts beyond what
  `--empty=drop` and `rerere` already handle. Both are bounded to
  cases the user has implicitly OK'd ("already in base" / "I already
  resolved this exact conflict").
- Do not use `-X ours` / `-X theirs` as a fallback. Those flags pick a
  side blindly and can silently change behavior.
- Do not use plain `git push --force`; always `--force-with-lease`.
- Do not run on a dirty working tree. The script refuses; do not try
  to stash automatically.
- Do not silently run on PRs the user did not author when an explicit
  PR number is passed: if the user names a PR they did not write, ask
  for confirmation before invoking the script.
- Do not modify PRs from forks. The script skips them; do not work
  around it by pushing to a personal fork without explicit instruction.
