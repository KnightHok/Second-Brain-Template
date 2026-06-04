# second-brain-template

A reusable scaffold for the **Obsidian + Continue + LM Studio** second brain workflow.

Designed for WSL2 (Ubuntu) + Windows 11, with Obsidian running natively on Windows and VSCode/Continue running inside WSL.

---

## What's included

```
.continue/
  agents/config.yaml        — workspace agent that injects CLAUDE.md
  prompts/
    brain.prompt            — /brain: loads _index.md into context
    decisions.prompt        — /decisions: loads decision log
    deadends.prompt         — /deadends: loads dead-ends log
    summarize.prompt        — /summarize: generates session log entry

obsidian-templates/
  Projects/PROJECT_NAME/
    _index.md               — project source of truth
    decisions.md            — D001+ decision log
    dead-ends.md            — DE001+ failed approaches
    session-log.md          — end-of-session entries

scripts/
  update-brain.sh           — reads Continue session, writes to vault

CLAUDE.md                   — compressed context for Continue (fill this in)
Makefile                    — make init / make brain-update
.update-brain.conf.example  — template for local path config
.gitignore                  — excludes .update-brain.conf
```

---

## Quick start

### 1. Use this template

Click **Use this template** on GitHub, or clone it into your project:

```bash
git clone https://github.com/YOUR_USERNAME/second-brain-template .
```

### 2. Run init

```bash
make init
```

This will prompt you for:
- Your Windows username
- Your project name
- (Optional) custom vault base path

Then it will:
- Write `.update-brain.conf` with your paths
- Create the Obsidian vault folder + files
- Makes `scripts/update-brain.sh` executable
- Patch all `.continue/prompts/` files with your username and project name

### 3. Fill in CLAUDE.md

Open `CLAUDE.md` and write a compressed description of your project. Keep it under ~500 tokens — it gets injected into every Continue session.

### 4. End-of-session loop

At the end of every coding session:

```
1. Run /summarize in Continue chat
2. Copy the output
3. make brain-update
4. Pick the session from the list
5. Paste the session log entry → ###END###
6. Paste any _index.md updates → ###END###
```

---

## Continue slash commands

| Command | What it does |
|---------|-------------|
| `/brain` | Loads `_index.md` — use at the start of a session |
| `/decisions` | Loads `decisions.md` — check before proposing changes |
| `/deadends` | Loads `dead-ends.md` — check before trying new approaches |
| `/summarize` | Generates a session log entry + `_index.md` diff |

---

## Environment

| Item | Expected value |
|------|---------------|
| OS | Windows 11 + WSL2 (Ubuntu) |
| VSCode | Running inside WSL via `code .` |
| LM Studio | Running on Windows at `http://localhost:1234/v1` |
| Obsidian | Running natively on Windows |
| Continue | Newer version with `agents/` folder support |

---

## Multi-project usage

Each project gets its own `.update-brain.conf`. Run `make init` once per project. The script is project-aware — it reads the conf from whatever directory you run it from.

---

## License

MIT
