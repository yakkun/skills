# skills

A personal collection of [Agent Skills](https://agentskills.io) for AI coding agents.

Each top-level directory is a skill that conforms to the
[Agent Skills specification](https://agentskills.io/specification),
so the contents are portable across any skills-compatible client
(Claude Code, Cursor, OpenCode, Goose, Gemini CLI, OpenAI Codex, …).

## Layout

```
skills/
├── <skill-name>/
│   ├── SKILL.md          # required: YAML frontmatter + instructions
│   ├── scripts/          # optional: executable helpers
│   ├── references/       # optional: extra docs loaded on demand
│   └── assets/           # optional: templates, data, images
├── README.md
├── CONTRIBUTING.md
└── LICENSE
```

No skills are published yet — see [CONTRIBUTING.md](CONTRIBUTING.md)
for the conventions used when adding new ones.

## Using a skill

How a skill is loaded depends on the client.

### Claude Code

Use the bundled installer to symlink every skill in this repo into
`~/.claude/skills/`:

```bash
./scripts/install.sh                         # symlink all skills (user-wide)
./scripts/install.sh my-skill another-skill  # only specific skills
./scripts/install.sh --project               # install into ./.claude/skills/
./scripts/install.sh --copy --force          # copy instead of symlink
./scripts/install.sh --dry-run               # preview only
./scripts/uninstall.sh                       # remove what was installed
```

Symlinks are the default so `git pull` updates take effect immediately.
Pass `--copy` if you want a snapshot that won't follow the repo.

### Other clients

See the [client showcase](https://agentskills.io/) for per-product
instructions. The directory layout is portable; only the install path
differs.

## License

[MIT](LICENSE) unless a specific skill declares its own `license` in
`SKILL.md` frontmatter.
