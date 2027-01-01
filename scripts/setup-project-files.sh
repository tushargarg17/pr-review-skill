#!/usr/bin/env bash
# Find the review rules and product scenarios files anywhere in the current git
# repository, and create a starter under .pr-review/ only for a kind that has
# none. Existing files are never changed.
#
# The SessionStart hook passes --hook (prints only when something was created).
# The skill runs it without, and gets the list of files to use.
set -u

mode="${1:-}"
templates="$(cd "$(dirname "${BASH_SOURCE[0]}")/../templates" && pwd)" || exit 0

# Only act inside a git work tree, so opening Claude elsewhere creates nothing.
root="$(git -C "${CLAUDE_PROJECT_DIR:-$PWD}" rev-parse --show-toplevel 2>/dev/null)" || exit 0
[ -n "$root" ] || exit 0

# A dotfiles repository in the home folder is not a project.
[ -n "${HOME:-}" ] && [ "$root" -ef "$HOME" ] && exit 0

# Every document on disk, ignored ones too, outside dependency, build and sample
# folders. If git cannot list them, create nothing: a duplicate is worse than none.
all="$(git -C "$root" -c core.quotePath=false ls-files --cached --others \
  --exclude=node_modules/ --exclude=vendor/ --exclude=third_party/ --exclude=dist/ --exclude=build/ \
  --exclude=target/ --exclude=coverage/ --exclude=.next/ --exclude=.venv/ --exclude=venv/ 2>/dev/null)" || exit 0
docs="$(printf '%s\n' "$all" |
  grep -E -i '\.(md|mdc|mdx|markdown|txt)$' |
  grep -E -i -v '^\.pr-review/|(^|/)(node_modules|vendor|third_party|dist|build|target|coverage|examples?|templates?|fixtures?|__tests__)/')"

ext='\.(md|mdc|mdx|markdown|txt)$'
rules_names="(^|/)((pr|peer|code|pull[-_ ]?request)[-_ ]?review([-_ ]?(rules?|guidelines?|guide|checklist|standards?|skill))?|review[-_ ]?(rules|guidelines|checklist|standards))$ext"
rules_other='^(\.github/|docs/)?review\.md$|(^|/)skills/(pr|peer|code)[-_]?review[^/]*/skill\.md$'
scenario_names="(^|/)((product|user|core|regression)[-_ ]?(scenarios?|flows?|journeys?)|scenarios)$ext"

# A manual install of this skill is not the project's own rules.
own_copy() {
  case "$1" in
    *.claude/skills/pr-review/SKILL.md) grep -qF '# PR Review (frontend code review)' "$root/$1" ;;
    *.claude/commands/pr-review.md) grep -qF 'Follow the `pr-review` skill' "$root/$1" ;;
    *) return 1 ;;
  esac
}

existing() {
  printf '%s\n' "$docs" | grep -E -i "$1" | while IFS= read -r file; do
    [ -f "$root/$file" ] || continue
    own_copy "$file" && continue
    # A link could lead outside the repository; say so to whoever writes to it.
    [ -L "$root/$file" ] && file="$file (symlink)"
    printf '%s\n' "$file"
  done
}

created=""
report=""
note() {
  report="$report$1
"
}

setup() { # kind, starter name, existing files
  local kind="$1" name="$2" found="$3" file
  local starter="$root/.pr-review/$2"

  if [ -n "$found" ]; then
    while IFS= read -r file; do note "$kind: $file"; done <<< "$found"
  fi

  # Never write through a symlink: a checkout could point it anywhere.
  [ -L "$root/.pr-review" ] && return

  if [ -e "$starter" ] || [ -L "$starter" ]; then
    if [ -n "$found" ] && cmp -s "$starter" "$templates/$name"; then
      note "blank starter, duplicates the above: .pr-review/$name"
    else
      note "$kind: .pr-review/$name"
    fi
    return
  fi

  [ -z "$found" ] || return
  mkdir -p "$root/.pr-review" 2>/dev/null || return
  # noclobber: a file that appears in the meantime is left alone.
  if (set -C; cat "$templates/$name" > "$starter") 2>/dev/null; then
    created="$created .pr-review/$name"
    note "$kind (new blank starter): .pr-review/$name"
  fi
}

setup rules rules.md "$(existing "$rules_names|$rules_other")"
setup scenarios scenarios.md "$(existing "$scenario_names")"

if [ "$mode" != "--hook" ]; then
  printf '%s' "$report"
  exit 0
fi

[ -n "$created" ] || exit 0

printf '{"systemMessage":"mergeproof created:%s","hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"The mergeproof plugin created these starter files in this repository:%s"}}\n' "$created" "$created"
