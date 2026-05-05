# AGENTS.md

Instructions for AI coding agents working on this repository.

## Repository purpose

A personal collection of Agent Skills conforming to the
[agentskills.io specification](https://agentskills.io/specification).
Each top-level directory holds one skill that is portable across any
skills-compatible client (Claude Code, Cursor, OpenCode, Goose, …).

## Layout rules

- One skill per top-level directory. The directory name **must equal**
  the `name` field in that skill's `SKILL.md` frontmatter.
- Every skill directory **must contain** a `SKILL.md` with valid YAML
  frontmatter. Optional subdirectories: `scripts/`, `references/`,
  `assets/`.
- Repo-level helpers (e.g. `install.sh`, `uninstall.sh`) live in the
  top-level `scripts/` directory and are **not** part of any skill.
- No nested skills. Reference files live one level deep from `SKILL.md`.

## Frontmatter constraints

| Field           | Required | Notes                                                                         |
| --------------- | -------- | ----------------------------------------------------------------------------- |
| `name`          | yes      | 1–64 chars, `[a-z0-9-]`, no leading/trailing/consecutive hyphens, matches dir |
| `description`   | yes      | 1–1024 chars; describe *what* it does and *when* to use it                    |
| `license`       | no       | License name or path to a bundled license file                                |
| `compatibility` | no       | ≤ 500 chars; only when there are real environment requirements                |
| `metadata`      | no       | Free-form string→string map                                                   |
| `allowed-tools` | no       | Space-separated tool allowlist (experimental)                                 |

See [`CONTRIBUTING.md`](CONTRIBUTING.md) for fuller guidance.

## Authoring conventions

- Keep `SKILL.md` under **500 lines**. Push detail into `references/`.
- Lean on **progressive disclosure**: description → body → referenced
  files, loaded only as needed.
- Reference other files with relative paths from the skill root.
- Scripts are self-contained or document their dependencies, and fail
  loudly with useful error messages.
- Prose, code, comments, and commit messages are written in **English**.
  Conversational replies to the user may be in Japanese.

## Validation

Before opening a PR, validate each skill with the reference tool:

```bash
# https://github.com/agentskills/agentskills/tree/main/skills-ref
skills-ref validate ./<skill-name>
```

## Working with this repo

- One skill (or one substantive change) per commit so the history reads
  as a list of capabilities added over time.
- Don't commit or push without explicit user confirmation.
- When in doubt about format compliance, consult
  <https://agentskills.io/specification>.
