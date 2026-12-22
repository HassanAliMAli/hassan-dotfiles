# playbook.md — Checklists (ship se pehle)

> Copy-paste checklists. Har item ek command ya ek sawal hai. Tick karke aage barho.
> Source: private research archive, §04.

---

## P1. Pre-launch code checks (5 commands) [T6]

```bash
npx knip                     # unused files + unused packages
npx jscpd src                # copy-paste duplicate code
npx madge --circular src     # circular imports
npx vite-bundle-visualizer   # kaunsa package bundle kha raha hai
npx react-scan init          # bekaar re-renders live highlight
```

**Kya dekho:**
- `knip` → "0 deleted" matlab dead code pada hai. Delete karo.
- `jscpd` → 12+ lines same = extract karo.
- `madge` → "Found 1 circular dependency" = fix karo, warna ajeeb bugs.
- bundle → tumhara app 5KB, react-dom 536KB, Lodash 181KB — dependency justify karo.
- react-scan → har 0.3s re-render ho raha hai magar sirf clock badla = memoize karo.

---

## P2. Login / auth audit (20 mistakes) [T9]

| # | Mistake | Fix |
|---|---|---|
| 1 | OTP no rate limit | 5 tries / 15 min |
| 2 | OTP in API response | Server-side only |
| 3 | OTP never expires | 5 min TTL |
| 4 | "Email not found" reveals users | Generic "check your email" |
| 5 | No lockout | Lock after 5 |
| 6 | Login check only on frontend | Server middleware |
| 7 | JWT secret = "secret" | 256-bit random, env |
| 8 | JWT decoded, not verified | `jwt.verify()` |
| 9 | Token in localStorage | HttpOnly cookie |
| 10 | Refresh token never rotates | Rotate + revoke old |
| 11 | Logout doesn't kill session | Server-side revoke |
| 12 | `isAdmin` from frontend | Server role check |
| 13 | Reset link works twice | Single-use token |
| 14 | Reset token guessable | 32-byte random |
| 15 | Email change without password | Re-auth required |
| 16 | Old sessions alive after reset | Invalidate all |
| 17 | OAuth state unchecked | CSRF state param |
| 18 | Admin page hidden only in UI | Server 403 |
| 19 | Default admin/admin123 | Force setup on first run |
| 20 | No 2FA on admin | TOTP mandatory |

**Rule:** "auth khud mat banao, library use karo."

---

## P3. Design publish checklist [T2]

- [ ] Alignment lines kam — sab kuch ek edge se shuru
- [ ] Meta tags + OG preview image
- [ ] Animations 24fps+
- [ ] Saare shades **ek hi hue** ke
- [ ] Buttons ek line mein (wrap na ho)
- [ ] Gradients eased (banding na ho)
- [ ] Code mein slashed zero (0 vs O)
- [ ] Overlaps group mein fade
- [ ] Highlights stick out (active state clear)
- [ ] Design system use hua
- [ ] Focus ring mojood
- [ ] Kuch sideways scroll nahi
- [ ] Text 12px se bara
- [ ] Urgency words mein, CAPS mein nahi
- [ ] Full screens `svh` mein
- [ ] Shadows color-tinted (grey nahi)
- [ ] Quote marks proper ("hang")

---

## P4. Security / legal launch gate [T11]

- [ ] Signup pe age/DOB field (COPPA)
- [ ] Fonts self-hosted (GDPR)
- [ ] Session replay off by default (CIPA)
- [ ] Emails: unsubscribe link + postal address (CAN-SPAM)
- [ ] Subscription: renewal terms button ke paas (CA B&P §17603)
- [ ] DMCA designated agent registered ($6)
- [ ] Privacy policy: CCPA / GDPR / UK GDPR / PIPEDA
- [ ] Card never stored; SSN last-4 only
- [ ] Upload: encrypt → 30 days → delete
- [ ] Threat map signed off + pen test report

---

## P5. 5 documents (project shuru karne se pehle) [T3]

1. **Security rules** — kya accept, kya block, kya secret
2. **Login rules** — kaun andar, kitni der, kya dikhega (Owner/Staff/Client matrix)
3. **Data rules** — kya rakha, kitne din, kaunsa mulk ka law
4. **Threat map** — har entry point + risk + pen test result
5. **Launch checklist** — har protection ka proof + sign-off

---

## P6. 15 files (bade project ke liye) [T14]

`CONSTRAINTS.md` · `ARCHITECTURE.md` · `DECISIONS.md` · `FLOW.md` · `CLAUDE.md` · `HANDOVER.md` · `CHECKLIST.md` · `BUGS.md` · `ROADMAP.md` · `ROLLBACK.md` · `DEPENDENCIES.md` · `DIFFS.md` · `ENV.template.md` · `MODELS.md` · `MENTAL-MODEL.md`

**Sab se zaroori 3:** `CONSTRAINTS.md` (AI kya chhu na sake), `DECISIONS.md` (kyun), `HANDOVER.md` (nayi chat ke liye context).

---

## P7. 6 documents (website ke liye) [T46]

`PRD.md` · `TRD.md` · `APP_FLOW.md` (Mermaid) · `DESIGN_BRIEF.md` (exact hex) · `SCHEMA.md` (ERD + RLS) · `IMPLEMENTATION_PLAN.md` (10–15 atomic tasks)
+ 7th: `DECISIONS.md`

---

## P8. Video edit pipeline [T16]

1. **Record** — OBS, mic alag track, 3 takes, clap sync, 1080x1920, raw read-only
2. **Transcribe** — Whisper/faster-whisper, word timestamps, "um" delete
3. **Cut** — `-c copy`, J-cut, jump cut 2–3s, proxy 540p
4. **Audio** — Demucs split, denoise → level, -14 LUFS, -1dB peak, duck music 20dB
5. **Captions** — 2–3 words/card, key word colour, ASS style, 90px margins
6. **Motion** — HyperFrames/Remotion/Manim, stills pehle
7. **FX** — Real-ESRGAN upscale, rembg cutout, one colour grade
8. **Repurpose** — 5 shorts, best moments pehle, face-track 9:16
9. **Ship** — cover 9:16+16:9, first frame hook, phone pe dekho, trial reel

**ffmpeg one-liners:**
```bash
-ss 0:10 -to 0:40 -c copy     # cut, no re-encode
loudnorm=I=-14                 # loudness
crop=ih*9/16:ih                # 9:16
subtitles=cap.srt              # burn captions
scale=1080:1920                # vertical
-crf 18 -preset slow           # quality
```

---

## P9. Vibe-coding discipline [T50]

- [ ] Niche pehle se paisa kama raha hai? (TrustMRR / Acquire.com)
- [ ] v1 mein **ek** feature? (3-hour timebox)
- [ ] Launch public? (Instagram + X, khud DM)
- [ ] 14 din ke numbers? → KILL / KEEP / DOUBLE DOWN
- [ ] Real Stripe numbers, fake hype nahi

---

## P10. Naya project — order of operations

```
1. Niche + ek feature decide          (T50)
2. 6 docs likho (/docs)               (T46)
3. Skills lagao (design + security)   (T48)
4. Build karo — plan pehle            (T27)
5. 5 pre-launch checks                (T6)
6. Legal gate                         (T11)
7. Launch public                      (T50)
8. Digest / handover likho             (global rule)
```

_Source: private research archive §04 · Verified 18 Dec 2026._
