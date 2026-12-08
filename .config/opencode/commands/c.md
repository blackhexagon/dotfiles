---
description: Commit current changes with a generated message
---

Create a git commit for the current changes in this repository.

## Current state

Branch: !`git branch --show-current`

Status:
!`git status --short`

Staged diff stat:
!`git diff --cached --stat`

Unstaged diff stat:
!`git diff --stat`

Recent commits:
!`git log --oneline -15`

Diff (staged first, then unstaged; may be truncated):
!`{ git diff --cached; git diff; } | head -n 1500`

## Extra instructions from the user

$ARGUMENTS

## Rules

- If something is already staged, commit only the staged changes. Do not stage anything else.
- If nothing is staged, stage the relevant tracked changes and new files with explicit paths.
  Never stage secrets, `.env` files, credentials, build output or other files that should not be in git. If unsure, ask.
- If the diff above is truncated, read the rest of the diff (`git diff`) before writing the message.
- If the changes clearly contain several unrelated logical changes, split them into several commits, one per change.
- Always use Conventional Commits v1.0.0, even if the recent commits use a different style:
  `type(optional scope)!: description`
  - Types: feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert.
  - Scope is optional. Use a short noun for the affected area, e.g. `feat(nvim): ...`.
  - Mark breaking changes with an exclamation mark after the type/scope (`feat(api)!: ...`), or with a `BREAKING CHANGE:` footer.
  - Write the description in English, lowercase, imperative mood.
  - Use the recent commits only to pick a consistent scope naming.
- Title: at most 72 characters, no trailing period.
- Body: only when the change is not obvious from the title. Explain why, not what. Use `-` for bullet points, no empty lines between bullets.
- Use plain ASCII only. No emoji. No `Co-authored-by` or "Generated with" trailers.
- Do not amend, do not use `--no-verify`, do not push.
- If a pre-commit hook fails, fix the problem, stage the fix and create a new commit.
- When done, run `git log --oneline -n <number of new commits>` and reply with only that output.
