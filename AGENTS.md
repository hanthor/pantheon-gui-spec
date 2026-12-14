# AGENTS.md - working on this repo

- Start with `SKILL.md` (router). Skills teach one pattern each; `SKILL.md` and `INDEX.md` never repeat skill content.
- Every factual claim cites upstream `file:line` (audited commit in each audit header) or a docs page slug. If you did not check it, write "unverified". Never invent Granite classes, icon names, or versions.
- Prefer Granite 7.9 API as documented in `components/`. Granite doc comments contain stale GTK3 code; the source and demo are the truth.
- Before finishing a change run: `scripts/validate-spec.sh`, `scripts/gen-index.sh`, `scripts/counts.sh --write`, `shellcheck scripts/*.sh`.
- Do not hand-write counts anywhere; do not edit generated blocks (`INDEX.md`, the counts block in `README.md`, `tokens/palette.md` table, `reference/icon-names.txt`).
- Do not mirror docs.elementary.io text beyond short quotes; license unknown.
- Applications built with this spec: respect AppCenter's rule against generative-AI-authored code, art, docs and packaging (`reference/anti-patterns.md`).
- Commit style: one commit per layer when adding a big feature; trailers follow the invoking user's instructions.
- Adding an audit: `skills/pantheon-audit/SKILL.md` and `audits/TEMPLATE.md`. Adding a skill: new `skills/<name>/SKILL.md` with `name` equal to the directory and a `description` that says when to use it.
