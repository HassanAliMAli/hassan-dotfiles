# MCP-MISSING.md — Jo MCPs abhi install nahi ho sakte

> `bootstrap.sh --mcp` sirf wahi MCP add karta hai jiski key `~/.config/secrets/<name>.key` mein ho.
> Yahan wo MCPs hain jo chat mein aaye, package verify hua, magar **key nahi** — isliye abhi install nahi.
> Jab key aa jaye: key file rakh do aur `bash bootstrap.sh --mcp` chalao.

## Table

| MCP | npm package (verified) | Key file | Kya karta hai | Source |
|---|---|---|---|---|
| **Figma** | `figma-developer-mcp` 0.13.3 | `~/.config/secrets/figma.key` | Figma files read/edit — design to code | [T27] |
| **Firecrawl** | `firecrawl-mcp` 3.45.0 | `~/.config/secrets/firecrawl.key` | Website → clean markdown/text | [T27] |
| **Notion** | `@notionhq/notion-mcp-server` 2.6.2 | `~/.config/secrets/notion.key` | Docs read/write/update | [T27] |
| **Perplexity** | `perplexity-mcp` 0.2.3 | `~/.config/secrets/perplexity.key` | Cited live web answers | [T27] |
| **GitHub (official)** | `@modelcontextprotocol/server-github` 2025.4.8 | `~/.config/secrets/github.key` | PR/code — **magar `apex-github` MCP pehle se mojood hai, iski zaroorat nahi** | [T27] |
| **21st.dev** | `@21st-dev/magic` 0.2.3 | `~/.config/secrets/magic.key` | 10,000+ UI components | [T15] |
| **Blender** | Python server (repo clone) | — (local, key nahi) | Claude Blender control — 3D scenes | [T38] |
| **fal.ai** | Remote MCP (fal.ai account) | `~/.config/secrets/fal.key` | Image/video/audio generation (Veo/Kling) | [T44] |

## Kyun install nahi kiya

1. **Key nahi hai** — Figma/Firecrawl/Notion/Perplexity/fal.ai ko paid/free API account chahiye. Bina key ke MCP add karna bekaar hai (server 401 dega).
2. **Duplicate** — `github` already `apex-github` se kaam kar raha hai.
3. **Blender** — local addon + Python server chahiye, npm package nahi; key nahi lagti magar Blender install karna hoga.

## Jab key mile — exact commands

```bash
# Figma
claude mcp add figma --env FIGMA_API_KEY="$(cat ~/.config/secrets/figma.key)" \
  -- npx -y figma-developer-mcp --stdio

# Firecrawl
claude mcp add firecrawl --env FIRECRAWL_API_KEY="$(cat ~/.config/secrets/firecrawl.key)" \
  -- npx -y firecrawl-mcp

# Notion
claude mcp add notion --env NOTION_TOKEN="$(cat ~/.config/secrets/notion.key)" \
  -- npx -y @notionhq/notion-mcp-server

# Perplexity
claude mcp add perplexity --env PERPLEXITY_API_KEY="$(cat ~/.config/secrets/perplexity.key)" \
  -- npx -y perplexity-mcp
```

Ya seedha: key file rakh ke `bash bootstrap.sh --mcp`.

## Jo MCP hain hi nahi (sirf CLI / extension)

| Cheez | Kya hai | Install |
|---|---|---|
| ffmpeg | CLI | `sudo apt install ffmpeg` |
| yt-dlp | CLI | `pipx install yt-dlp` |
| vercel | CLI | `npm i -g vercel` |
| gh | CLI | `sudo apt install gh` |
| Ollama | local runtime | `curl -fsSL https://ollama.com/install.sh \| sh` |
| Claude in Chrome | browser extension | Chrome Web Store |
| Gmail / Calendar / Drive / Slack / Zapier | integrations (MCP nahi) | alag connectors |

## Verify (kabhi bhi)

```bash
claude mcp list     # sab servers + health
ls ~/.config/secrets/*.key   # kaunsi key mojood hai (naam only)
```

_Source: `important_organized.md` §01 · npm registry + `claude mcp list` verified 18 Dec 2026._
