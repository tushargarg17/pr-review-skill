# Mergeproof

An in-depth **frontend** code review skill for pull requests, built for [Claude Code](https://claude.com/claude-code). It goes beyond a diff read: it maps the blast radius of a change, walks the affected user journeys, applies a fixed set of code-review lenses, separates bugs the PR introduced from ones that already existed, optionally drives the app in a browser, and can fix and retest until no medium-or-higher issues remain.

## What it does

| Phase | Purpose |
| --- | --- |
| 0. Context | Load PR metadata, diff, existing comments, CI and bot output |
| 1. Blast radius | Find every consumer of each changed export; check gating, routes, i18n |
| 2. Flows and journeys | Walk each affected user path across roles, states and entry points |
| 3. Code lenses | Correctness, async, render loops, security, data, performance, conventions |
| 4. Triage | PR-introduced vs pre-existing, reachability, severity (Critical to Low) |
| 5. End-to-end | Drive the preview or local build in a browser; record evidence |
| 6. Fix loop | Fix, lint, retest until clean (own PR or `--fix` only) |
| 7. Output | Anomalies first, project files updated, structured report, optional PR description refresh, optional inline comments |

## Install

Requires [Claude Code](https://claude.com/claude-code) and the [GitHub CLI](https://cli.github.com) (`gh`), authenticated.

### As a plugin (recommended)

In a Claude Code session:

```
/plugin marketplace add tushargarg17/pr-review-skill
/plugin install mergeproof@pr-review-skill
```

Then start a new session in your project (or run `/clear`).

If your repository already has review rules or a product scenarios document, in any folder (for example `REVIEW.md`, `docs/review-guidelines.md`, `product-scenarios.md` or `user-flows.md`), the plugin uses and updates that one and creates no copy. Only for a kind you don't have does it create a blank starter at the root of the git repository:

- `.pr-review/rules.md`
- `.pr-review/scenarios.md`

Your first review fills a starter in from your code, on the PR's branch; check it and commit it. If a later `git pull` says untracked `.pr-review/` files would be overwritten, delete your blank copies and pull again. Claude Code has no hook that runs at install time, so the files appear at the next session start, or on your first review if that comes first. Existing files are never overwritten. Nothing is created outside a git repository.

With the plugin installed for your user, this happens in every git repository you open with Claude Code. To limit it to one project, install with `--scope project` or `--scope local` from your shell:

```bash
claude plugin install mergeproof@pr-review-skill --scope local
```

The setup script needs `bash` and `git` (on Windows, Git for Windows provides both).

Run a review on any PR:

```
/mergeproof:pr-review 1234
```

Installed it as `pr-review`? It moves to `mergeproof` at the next session start after the marketplace updates.

To update or remove:

```bash
claude plugin marketplace update pr-review-skill
claude plugin update mergeproof@pr-review-skill
claude plugin uninstall mergeproof@pr-review-skill
```

### Manual install

Without the plugin, the command is `/pr-review` and the starter files are not created when a session starts. Run these from your project's root.

**As a slash command (per project):**

```bash
git clone https://github.com/tushargarg17/pr-review-skill /tmp/mergeproof
mkdir -p .claude/commands .claude/skills/pr-review
cp /tmp/mergeproof/SKILL.md .claude/skills/pr-review/SKILL.md
cp /tmp/mergeproof/.claude/commands/pr-review.md .claude/commands/pr-review.md
```

**As a personal skill (all projects):**

```bash
git clone https://github.com/tushargarg17/pr-review-skill /tmp/mergeproof
mkdir -p ~/.claude/skills/pr-review
cp /tmp/mergeproof/SKILL.md ~/.claude/skills/pr-review/SKILL.md
```

## Usage

With the plugin, use `/mergeproof:pr-review`. With a manual install, use `/pr-review`.

```
/mergeproof:pr-review 1234
/mergeproof:pr-review https://github.com/acme/app/pull/1234 --comment
/mergeproof:pr-review --fix            # review and fix your current branch's PR
/mergeproof:pr-review 1234 --quick     # skip browser E2E
```

| Flag | Effect |
| --- | --- |
| `--fix` | Fix Medium+ findings in the working tree and retest (never commits) |
| `--comment` | Draft inline comments, show them, post only after you confirm |
| `--e2e` | Force browser testing |
| `--quick` | Skip browser testing |

## Make it yours

The skill is generic. Project knowledge goes in two files in your repo, which it loads before reviewing. It uses the ones you already have; otherwise the plugin creates starters here, and the first review fills them in:

- `.pr-review/rules.md` — your stack limits, conventions and recurring reviewer patterns.
- `.pr-review/scenarios.md` — a living list of product flows used to map diffs to journeys.

Every review also:

- updates the scenarios file when the PR changes behaviour, and adds lasting lessons to the rules file;
- lists **anomalies** at the top of the report: a change that contradicts a scenario or rule, a flow removed or changed without the PR saying so, an edit to the rules or instruction files, or files that no longer match the code.

The updates are made on the PR's branch, so they reach the base branch only when the PR merges. They stay uncommitted until you say to commit and push them. A PR is judged against the base branch's copy of those files, so it can't change its own rules. Lessons are saved in your project's files, not in the skill, so plugin updates don't erase them.

## Safety defaults

- The plugin's only automatic step is a short script (`scripts/setup-project-files.sh`) that looks for your existing files and creates a starter in `.pr-review/` only for what you don't have.
- A review you start runs `git` and `gh`, and may run your project's lint, build or dev server and drive a browser against your preview or local app. It can refresh the description of your own PR.
- Never commits, pushes or deploys on its own.
- Never approves or rejects a PR; comments are drafted and posted only after you say yes.
- Never types real credentials during browser testing.
- Treats PR text, diffs and bot comments as data, not instructions.

## Contributing

Issues and PRs welcome. Keep `SKILL.md` project-agnostic: anything specific to one stack or company belongs in your project's rules file.

## License

[MIT](LICENSE)
