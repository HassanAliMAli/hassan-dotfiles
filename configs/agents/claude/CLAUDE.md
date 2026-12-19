# Global rules

Ye file har Claude Code session par load hoti hai.

---

# Shared memory — Second Brain (apex-brain)

Ye machine par ek local second brain hai jo tum sab agents share karte ho:
`~/Desktop/Second_Brain`. Us mein pichhle sessions, projects aur unke agle
qadam likhe hain. Network nahi, shell nahi — sab kuch local Markdown hai.

**Kaam shuru karne se pehle** (MCP server `apex-brain`):

1. `brain_rules()` — poora contract, ek dafa.
2. `brain_context()` — `51 Handoff.md` + latest sessions.
3. `brain_search("...")` — pehle se ye kaam ho chuka hai? dobara mat karo.

**Kaam khatam karne par** — ye step chhorna mana hai:

```
brain_session_log(
  agent="claude" | "codex" | "opencode" | "gemini",   # apna naam
  project="<project>",
  summary="2-4 jumle Roman Urdu mein: kya kiya, kya toota",
  next_step="agla qadam, ek jumla"
)
```

Ye `50 Sessions/` mein digest likhta hai aur `51 Handoff.md` khud update karta hai.
Isi se agla agent (Claude, Codex, OpenCode, Gemini, koi bhi) wahan se shuru karta
hai jahan tum ne chhora. Summary ke baghair agla agent andhere mein hoga.

**Likhte waqt:**

- `brain_note_write` par mojooda note ke liye `expected_hash` lazmi hai
  (`brain_read` se milta hai). `managed: false` note kabhi mat chhedo.
- Key, token, password, `.env` — note mein nahi, commit mein nahi. Server khud
  scrub karta hai, magar tum bhi mat likho.
- Link sirf tab jab source mein waqai ho.
- Jhooti kamyabi ka dawa nahi. Jo verify nahi hua, likho "verify nahi hua".

Runbook: `~/Desktop/Second_Brain/99 System/Runbook.md`.

---

# Agent Pack — bina bole use karo (hassan-dotfiles)

Ye repo ~137 skills (upstream se fetch) aur ek knowledge pack ke saath aata hai. **User ke bole baghair**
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
ship karne se pehle `playbook.md`. Ye user ki apni chat (44 Instagram reels) se banaya gaya hai —
wahi taste aur rules jo user chahta hai.

**Skills:** `~/.claude/skills/` aur `~/.agents/skills/` mein 137 skills symlinked hain
(taste-skill, apple-design, impeccable, ui-ux-pro-max, hallmark, humanizer, marketingskills,
seed-skill, ponytail, graphify, scrapling, diagram-design, last30days, emil-design-eng...).
Kisi task pe pehle relevant skill dhoondo, phir kaam karo.

**Refresh:** `bash bootstrap.sh --skills` — skills upstream repos se fetch hote hain
(`manifest/skills.tsv`), repo mein skill files commit nahi hoti. `bash bootstrap.sh`
khud checkout latest `main` par fast-forward karta hai, phir skills fetch karta hai aur
links + knowledge lagata hai. Naya upstream skill `manifest/skills.tsv` mein add karo.

**Rule:** jab user "tum khud best decision do" bole — `decisions.md` ke defaults use karo,
magar paisa/product/deploy ke faisle user se poochho.
