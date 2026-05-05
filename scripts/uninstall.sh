#!/usr/bin/env bash
# Remove skills installed by install.sh from a Claude Code skills directory.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

TARGET=""
FORCE=0
DRY_RUN=0
SKILLS=()

usage() {
  cat <<'EOF'
Usage: uninstall.sh [options] [skill ...]

Remove skill directories from a Claude Code skills directory.

Symlinks at the destination are always removed. Real directories (copy-mode
installs) are only removed when --force is passed, to avoid clobbering
unrelated content.

Options:
  --target <dir>   Destination directory (default: ~/.claude/skills)
  --project        Shortcut for --target ./.claude/skills
  --force          Also remove non-symlink directories at the destination
  --dry-run        Print actions without changing anything
  -h, --help       Show this help

If no skills are listed, every top-level directory in the repo that contains
a SKILL.md file is uninstalled.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target) TARGET="$2"; shift 2;;
    --target=*) TARGET="${1#*=}"; shift;;
    --project) TARGET="$REPO_ROOT/.claude/skills"; shift;;
    --force) FORCE=1; shift;;
    --dry-run) DRY_RUN=1; shift;;
    -h|--help) usage; exit 0;;
    --) shift; while [[ $# -gt 0 ]]; do SKILLS+=("$1"); shift; done;;
    -*) echo "Unknown option: $1" >&2; usage >&2; exit 2;;
    *) SKILLS+=("$1"); shift;;
  esac
done

if [[ -z "$TARGET" ]]; then
  TARGET="$HOME/.claude/skills"
fi

if [[ ${#SKILLS[@]} -eq 0 ]]; then
  while IFS= read -r dir; do
    SKILLS+=("$(basename "$dir")")
  done < <(find "$REPO_ROOT" -mindepth 1 -maxdepth 1 -type d \
                ! -name '.git' \
                -exec test -f '{}/SKILL.md' \; -print | sort)
fi

if [[ ${#SKILLS[@]} -eq 0 ]]; then
  echo "No skills to remove." >&2
  exit 0
fi

run() {
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '+ %s\n' "$*"
  else
    "$@"
  fi
}

removed=0
skipped=0

for name in "${SKILLS[@]}"; do
  dest="$TARGET/$name"

  if [[ -L "$dest" ]]; then
    run rm "$dest"
    echo "unlink: $name"
    removed=$((removed + 1))
    continue
  fi

  if [[ -d "$dest" ]]; then
    if [[ $FORCE -ne 1 ]]; then
      echo "skip: $name (real directory; pass --force to remove)" >&2
      skipped=$((skipped + 1))
      continue
    fi
    run rm -rf "$dest"
    echo "remove: $name"
    removed=$((removed + 1))
    continue
  fi

  if [[ -e "$dest" ]]; then
    echo "skip: $name (unexpected file type at $dest)" >&2
    skipped=$((skipped + 1))
    continue
  fi

  echo "skip: $name (not installed at $dest)"
  skipped=$((skipped + 1))
done

echo
echo "Done: $removed removed, $skipped skipped. Target: $TARGET"
