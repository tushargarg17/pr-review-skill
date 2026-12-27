#!/usr/bin/env bash
# Create .pr-review/rules.md and .pr-review/scenarios.md at the root of the
# current git repository if they are missing. Existing files are never changed.
# Run by the plugin's SessionStart hook, and by the skill before a review.
set -u

templates="$(cd "$(dirname "${BASH_SOURCE[0]}")/../templates" && pwd)" || exit 0

# Only act inside a git work tree, so opening Claude elsewhere creates nothing.
root="$(git -C "${CLAUDE_PROJECT_DIR:-$PWD}" rev-parse --show-toplevel 2>/dev/null)" || exit 0
[ -n "$root" ] || exit 0

# A dotfiles repository in the home folder is not a project.
[ -n "${HOME:-}" ] && [ "$root" -ef "$HOME" ] && exit 0

dir="$root/.pr-review"
# Never write through a symlink: a checkout could point it anywhere.
[ -L "$dir" ] && exit 0
mkdir -p "$dir" 2>/dev/null || exit 0

created=""
for name in rules.md scenarios.md; do
  target="$dir/$name"
  if [ -e "$target" ] || [ -L "$target" ]; then
    continue
  fi
  # noclobber: a file that appears in the meantime is left alone.
  if (set -C; cat "$templates/$name" > "$target") 2>/dev/null; then
    created="$created .pr-review/$name"
  fi
done

[ -n "$created" ] || exit 0

printf '{"systemMessage":"mergeproof created:%s","hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"The mergeproof plugin created these starter files in this repository:%s"}}\n' "$created" "$created"
