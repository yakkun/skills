#!/usr/bin/env bash
# Install skills from this repo into a Claude Code skills directory.
#
# By default each top-level skill directory (one containing SKILL.md) is
# symlinked into ~/.claude/skills/. See `install.sh --help` for options.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

TARGET=""
COPY=0
FORCE=0
DRY_RUN=0
SKILLS=()

usage() {
  cat <<'EOF'
Usage: install.sh [options] [skill ...]

Install skill directories from this repo into a Claude Code skills directory.

Options:
  --target <dir>   Destination directory (default: ~/.claude/skills)
  --project        Shortcut for --target ./.claude/skills
  --copy           Copy files instead of creating symlinks
  --force          Overwrite existing skill directories at the destination
  --dry-run        Print actions without changing anything
  -h, --help       Show this help

If no skills are listed, every top-level directory in the repo that contains
a SKILL.md file is installed.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target) TARGET="$2"; shift 2;;
    --target=*) TARGET="${1#*=}"; shift;;
    --project) TARGET="$REPO_ROOT/.claude/skills"; shift;;
    --copy) COPY=1; shift;;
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
  echo "No skills found in $REPO_ROOT (no top-level dir contains a SKILL.md)." >&2
  exit 0
fi

run() {
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '+ %s\n' "$*"
  else
    "$@"
  fi
}

if [[ ! -d "$TARGET" ]]; then
  run mkdir -p "$TARGET"
fi

installed=0
skipped=0

for name in "${SKILLS[@]}"; do
  src="$REPO_ROOT/$name"
  dest="$TARGET/$name"

  if [[ ! -d "$src" ]]; then
    echo "skip: $name (no such directory in repo)" >&2
    skipped=$((skipped + 1))
    continue
  fi
  if [[ ! -f "$src/SKILL.md" ]]; then
    echo "skip: $name (missing SKILL.md)" >&2
    skipped=$((skipped + 1))
    continue
  fi

  if [[ -L "$dest" || -e "$dest" ]]; then
    if [[ $COPY -eq 0 && -L "$dest" ]]; then
      current="$(readlink "$dest")"
      if [[ "$current" == "$src" ]]; then
        echo "ok:   $name (already linked)"
        installed=$((installed + 1))
        continue
      fi
    fi
    if [[ $FORCE -ne 1 ]]; then
      echo "skip: $name (destination exists; pass --force to overwrite)" >&2
      skipped=$((skipped + 1))
      continue
    fi
    run rm -rf "$dest"
  fi

  if [[ $COPY -eq 1 ]]; then
    run cp -R "$src" "$dest"
    echo "copy: $name -> $dest"
  else
    run ln -s "$src" "$dest"
    echo "link: $name -> $dest"
  fi
  installed=$((installed + 1))
done

echo
echo "Done: $installed installed, $skipped skipped. Target: $TARGET"
