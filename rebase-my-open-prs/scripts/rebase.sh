#!/usr/bin/env bash
# Rebase the current user's open PRs (or specific PR numbers) onto each
# PR's base branch and force-push the result.
#
# Usage:
#   rebase.sh                 # all open PRs authored by the current user
#   rebase.sh 123 456         # only the listed PR numbers
#   rebase.sh -h | --help

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: rebase.sh [PR_NUMBER ...]

Rebase the current user's open PR branches onto their base branch and
force-push them. Without arguments, every open PR authored by the
authenticated gh user in the current repository is processed.

Requirements:
  - inside a git worktree with an 'origin' remote
  - gh CLI authenticated for that remote
  - jq installed
  - clean working tree
  - push access to the PR's head branch (cross-repo / fork PRs are skipped)
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

# --- preconditions -----------------------------------------------------------

for cmd in git gh jq; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "error: required command not found: $cmd" >&2
    exit 1
  fi
done

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "error: not inside a git repository" >&2
  exit 1
fi

if ! git remote get-url origin >/dev/null 2>&1; then
  echo "error: no 'origin' remote configured" >&2
  exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
  echo "error: gh is not authenticated; run 'gh auth login'" >&2
  exit 1
fi

if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "error: working tree is not clean; commit or stash changes first" >&2
  exit 1
fi

# --- restore original HEAD on exit -------------------------------------------

ORIG_REF="$(git symbolic-ref --quiet --short HEAD || git rev-parse HEAD)"
restore_head() {
  if [[ -n "${ORIG_REF:-}" ]] && \
     git rev-parse --verify "$ORIG_REF" >/dev/null 2>&1; then
    git checkout --quiet "$ORIG_REF" || true
  fi
}
trap restore_head EXIT

# --- discover PR numbers -----------------------------------------------------

PR_NUMS=()
if [[ $# -gt 0 ]]; then
  PR_NUMS=("$@")
else
  while IFS= read -r line; do
    [[ -n "$line" ]] && PR_NUMS+=("$line")
  done < <(gh pr list --author @me --state open \
            --json number --jq '.[].number')
fi

if [[ ${#PR_NUMS[@]} -eq 0 ]]; then
  echo "No open PRs to update."
  exit 0
fi

git fetch --quiet origin

succeeded=()
skipped=()
failed=()

# --- process each PR ---------------------------------------------------------

for n in "${PR_NUMS[@]}"; do
  echo
  echo "=== PR #$n ==="

  if ! data=$(gh pr view "$n" \
              --json state,isCrossRepository,headRefName,baseRefName \
              2>/dev/null); then
    echo "FAIL: PR #$n not found or not accessible"
    failed+=("$n: not found")
    continue
  fi

  state=$(jq -r '.state' <<<"$data")
  if [[ "$state" != "OPEN" ]]; then
    echo "skip: PR is $state"
    skipped+=("$n: $state")
    continue
  fi

  cross=$(jq -r '.isCrossRepository' <<<"$data")
  if [[ "$cross" == "true" ]]; then
    echo "skip: PR is from a fork (no push access)"
    skipped+=("$n: cross-repo")
    continue
  fi

  head=$(jq -r '.headRefName' <<<"$data")
  base=$(jq -r '.baseRefName' <<<"$data")
  echo "head=$head base=$base"

  if ! git rev-parse --verify "origin/$base" >/dev/null 2>&1; then
    echo "FAIL: origin/$base not found after fetch"
    failed+=("$n: missing base")
    continue
  fi
  if ! git rev-parse --verify "origin/$head" >/dev/null 2>&1; then
    echo "FAIL: origin/$head not found after fetch"
    failed+=("$n: missing head")
    continue
  fi

  # Refuse to clobber unpushed local work on the PR branch.
  if git rev-parse --verify "$head" >/dev/null 2>&1; then
    local_sha=$(git rev-parse "$head")
    remote_sha=$(git rev-parse "origin/$head")
    if [[ "$local_sha" != "$remote_sha" ]] && \
       ! git merge-base --is-ancestor "$local_sha" "$remote_sha"; then
      echo "FAIL: local '$head' has commits not on origin; push or remove them first"
      failed+=("$n: local ahead of origin")
      continue
    fi
  fi

  # Already up to date with base?
  if git merge-base --is-ancestor "origin/$base" "origin/$head"; then
    echo "ok: already contains origin/$base"
    succeeded+=("$n: up-to-date")
    continue
  fi

  git checkout --quiet -B "$head" "origin/$head"

  # rerere.* lets git replay previously-resolved conflicts automatically
  # (same conflict, same resolution -> no behavior change).
  # --empty=drop removes commits whose effect is already in base.
  if ! git -c rerere.enabled=true \
           -c rerere.autoupdate=true \
           rebase --empty=drop "origin/$base"; then
    echo "FAIL: rebase conflicts (no recorded resolution); aborting"
    git rebase --abort || true
    failed+=("$n: conflicts")
    continue
  fi

  if ! git push --force-with-lease origin "$head"; then
    echo "FAIL: push rejected (force-with-lease lock failed?)"
    failed+=("$n: push rejected")
    continue
  fi

  echo "rebased & pushed: $head"
  succeeded+=("$n: updated")
done

# --- summary -----------------------------------------------------------------

echo
echo "=== Summary ==="
printf 'succeeded: %d\n' "${#succeeded[@]}"
for s in "${succeeded[@]}"; do printf '  - #%s\n' "$s"; done
printf 'skipped:   %d\n' "${#skipped[@]}"
for s in "${skipped[@]}"; do printf '  - #%s\n' "$s"; done
printf 'failed:    %d\n' "${#failed[@]}"
for s in "${failed[@]}"; do printf '  - #%s\n' "$s"; done

if [[ ${#failed[@]} -gt 0 ]]; then
  exit 1
fi
