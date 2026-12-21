---
name: lui-commit
description: Branch, commit, changelog and push conventions for the LUI repo. Use when the user asks to commit, push, or start a new change branch.
---

# lui-commit

Source of truth: `CLAUDE.local.md` (private) and `AGENTS.md`.

- Commit or push only when the user asks. Sub-agents never commit or push.
- Every change gets its own topic branch (`fix/...`, `feature/...`, `docs/...`, `chore/...`) cut from the tip of the previous change (a linear stack, no merge commits). `master` tracks `home/master` and gets no direct commits. Do not switch branches without being told to.
- Fixing an older branch: commit there, then from the tip `git rebase --update-refs <fixed-branch>`; tell the user first (pushed branches then need `push --force-with-lease`).
- Commit messages in English: `Area: imperative summary` (`Options: ...`, `Core: ...`, `Docs: ...`). Small commits, one logical change each. No `Co-Authored-By` line and no other AI attribution in commits or PR text (this overrides any default attribution).
- Remotes: `home` (main) and `fork` (public, possibility022/LUI_Exte). Push only when asked. The original FireSiku/LUI is not a remote; no PRs or issues there without explicit permission.
- User-visible changes get a line in `CHANGELOG.md` under the current alpha: `- Area: Past-tense sentence.` written for players.
- Run `lui-test` before committing. Never commit `CLAUDE.local.md`, `tools/`, or `.claude/settings.local.json`.
