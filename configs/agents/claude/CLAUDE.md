# Global rules

Ye file har Claude Code session par load hoti hai.

---

# Agent Pack — bina bole use karo (hassan-dotfiles)

Ye repo ~349 skills (upstream se fetch) aur ek knowledge pack ke saath aata hai. **User ke bole baghair**
ye parho aur apply karo:

1. `~/.config/hdf/knowledge/AGENTS.md` — entry point + authority order + defaults.
2. `~/.config/hdf/knowledge/decisions.md` — design/code/security ke default faisle.
3. `~/.config/hdf/knowledge/playbook.md` — launch/login/design/video checklists.
4. `~/.config/hdf/knowledge/prompts.md` — ready prompts (dashboard, video, docs, business).
5. `~/.config/hdf/knowledge/MCP-MISSING.md` — jo MCPs key ke baghair install nahi hue.
6. `~/.config/hdf/knowledge/rules.md` — **best practices master** (design/code/security/legal/video/SEO). Har kaam se pehle.
7. `~/.config/hdf/knowledge/prompts-pack.md` — 76 ready master prompts (dashboard, video, design, docs, SEO).
8. `~/.config/hdf/knowledge/global-rules.md` — **universal one-liners** (Android/Windows/Linux/web/backend/CLI/data-trading), P0–P3. Project rules is se upar.

**Kab parho:** har naye task ke shuru mein `AGENTS.md`; UI/code likhne se pehle `decisions.md`;
ship karne se pehle `playbook.md`. Ye rules wahi taste aur standards hain jo is setup ke saath aate hain.

**Skills:** `~/.claude/skills/` aur `~/.agents/skills/` mein 349 skills symlinked hain
(taste-skill, apple-design, impeccable, ui-ux-pro-max, hallmark, humanizer, marketingskills,
seed-skill, ponytail, graphify, scrapling, diagram-design, last30days, emil-design-eng...).
Kisi task pe pehle relevant skill dhoondo, phir kaam karo.

**Refresh:** `bash bootstrap.sh` (choice 4, skills) — skills upstream repos se fetch hote hain
(`manifest/skills.tsv`), repo mein skill files commit nahi hoti. `bash bootstrap.sh`
khud checkout latest `main` par fast-forward karta hai, phir skills fetch karta hai aur
links + knowledge lagata hai. Naya upstream skill `manifest/skills.tsv` mein add karo.

**Rule:** jab user "tum khud best decision do" bole — `decisions.md` ke defaults use karo,
magar paisa/product/deploy ke faisle user se poochho.
