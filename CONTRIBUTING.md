# Contributing

Every skill in this repository must comply with the
[Agent Skills specification](https://agentskills.io/specification).

## Adding a new skill

1. Create a directory at the repository root. The directory name **must**
   match the `name` field in `SKILL.md` frontmatter.
2. Add a `SKILL.md` file with at minimum:

   ```markdown
   ---
   name: my-skill
   description: One or two sentences describing what the skill does AND when to use it. Include keywords the agent can match against.
   ---

   # Instructions

   Step-by-step guidance for the agent goes here.
   ```

3. Optionally add `scripts/`, `references/`, and `assets/` directories.

## Frontmatter rules

| Field           | Required | Notes                                                                            |
| --------------- | -------- | -------------------------------------------------------------------------------- |
| `name`          | yes      | 1–64 chars, `[a-z0-9-]`, no leading/trailing/consecutive hyphens, matches dir.   |
| `description`   | yes      | 1–1024 chars. State *what* it does and *when* to use it.                         |
| `license`       | no       | License name or path to a bundled license file.                                  |
| `compatibility` | no       | ≤ 500 chars. Only set when there are real environment requirements.              |
| `metadata`      | no       | Free-form string→string map.                                                     |
| `allowed-tools` | no       | Space-separated tool allowlist (experimental).                                   |

## Authoring guidelines

- Keep `SKILL.md` under **500 lines**. Push detail into `references/`.
- Lean on **progressive disclosure**: the description loads always, the
  body loads on activation, referenced files load only when needed.
- Reference other files with relative paths from the skill root and keep
  the tree shallow (one level deep is plenty).
- Scripts should be self-contained or document their dependencies, and
  fail loudly with useful error messages.

## Validation

Validate a skill locally with the reference tool:

```bash
# https://github.com/agentskills/agentskills/tree/main/skills-ref
skills-ref validate ./<skill-name>
```

## Conventions in this repo

- All prose, code, comments, and commit messages are written in English.
- One skill per top-level directory. No nested skills.
- Commit each new skill (or substantive change) as its own commit so
  the history reads as a list of capabilities added over time.
