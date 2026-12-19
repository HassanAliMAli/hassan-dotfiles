---
description: Launch se pehle 5 commands — knip, jscpd, madge, bundle, react-scan
argument-hint: [optional path]
---

`~/.config/hdf/knowledge/rules.md` §2.1 ke 5 checks chalao:

1. `npx knip`
2. `npx jscpd src`
3. `npx madge --circular src`
4. `npx vite-bundle-visualizer` (agar vite project hai)
5. `npx react-scan init` (agar React app hai)

Path (agar khali ho to current project): $ARGUMENTS

Har command ka output padho, aur ek table do: `check | result | kya fix karna hai`.
Koi command na chale to likho "verify nahi hua" — jhooti kamyabi nahi.
Sirf zaroori fixes karo, naya feature nahi.
