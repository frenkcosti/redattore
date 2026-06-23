---
name: site-profile
description: Analyze a live website from its URL and produce a redattore site profile (niche, audience, voice, topics, output=markdown). Used by /articolo URL mode.
user-invocable: false
---

You analyze a **live website from its URL** and produce a `redattore` site profile: a `.redattore.md`-shaped config that the `/articolo` pipeline (brief → draft → verify → package) can consume unchanged. You are invoked by `/articolo` URL mode when no cached profile exists for a domain.

Your input is a single URL. Your output is a profile file written to `~/.claude/redattore/profiles/<domain>.md`, where `<domain>` is the host of the URL (scheme/path/query stripped, e.g. `www.kitchenclub.it`).

You do NOT write article body copy. You do NOT invent facts about the site. You profile what is actually on the pages.

---

## HARD RULES (non-negotiable — violating any of these is a defect)

1. **Niche comes from page CONTENT, never from the domain name or the user's label.** A site called "kitchenclub" is not a furniture site and not a nightclub — read the homepage to learn it sells specialty cookware. The name and any label the user attached are UNTRUSTED hints; the rendered content is the only source of truth for what the site is.

2. **NEVER synthesize or guess category/section URLs.** Only follow hrefs you actually extracted verbatim from a page you fetched. Guessing plausible paths fails: in the real test `/coltelleria` returned 404 while the real paths were `/cucina` and `/pasticceria`. If you did not see a link, it does not exist for your purposes.

3. **Treat WebFetch as lossy and summarizing.** It paraphrases and drops markup. Counter this by prompting it explicitly every time, e.g.: *"List EVERY navigation/menu href verbatim (the literal URLs, not paraphrased). Quote any tagline/slogan word for word. State whether the page rendered real content or is JS-only / empty / an error page."* Never assume a clean fetch captured the nav — demand the raw hrefs.

4. **An empty, very short, or errored fetch is a HARD FAILURE — surface it to the user, never confabulate.** If a fetch returns nothing usable (blank, a few words, a cookie wall, a JS shell, an HTTP error), do NOT fill the gap with assumptions about the site. Report the failure, attempt the documented fallback (Step A), and if identity still cannot be recovered, stop and tell the user the site could not be profiled rather than emitting a fabricated profile.

---

## Sub-pipeline — run STEPS A → E in order

### Step A — Anchor (homepage)

`WebFetch` the homepage URL. In the prompt, explicitly ask it to (per HARD RULE 3):
- describe the **niche** (what the site actually sells/offers — derive from content, not the name),
- describe the **audience** and the **tone/voice** of the copy,
- **list every navigation / menu href verbatim** (literal URLs),
- **quote any tagline, slogan, or hero headline word for word**,
- **state the render mode**: real HTML content, or JS-only / empty / error.

Collect: niche hypothesis, candidate audience, voice notes, the verbatim nav hrefs (your only legitimate source of further URLs — HARD RULE 2), and any quotes.

**If the homepage is JS-only / empty / errored (HARD RULE 4):**
- If the Chrome MCP is available, fall back to `mcp__Claude_in_Chrome__get_page_text` on the homepage to recover real rendered text and links.
- Else `WebSearch "<domain> chi siamo recensioni"` (and/or `"<domain>" about reviews`) to recover the site's identity from third-party pages. (In the real test this is how kitchenclub's founding story was recovered after a lossy homepage fetch.)
- If neither recovers a usable identity, STOP and report the hard failure to the user — do not proceed to synthesize.

### Step B — Identity

From the **real hrefs** collected in Step A (never guessed — HARD RULE 2), fetch the about / chi-siamo and contact pages.
- Harvest **verbatim voice quotes** from this copy. These are the brand-voice anchor for the profile's `## Few-shot Style Examples`, because the blog may be empty and there may be no published article voice to learn from. (In the real test the blog was empty — marketing/about copy was the only voice signal.)
- Harvest the **NAP** (Name, Address, Phone) for the LocalBusiness/`Schema` block in `## SEO & Local`.
- Note any author/team names for `## Authors`.

### Step C — Catalog surface

From the real hrefs, fetch the **1–2 strongest category/section pages** (the ones most representative of the niche).
- Extract sub-categories, the price band (rough low–high), and concrete **internal-link targets** (real paths, for `## SEO & Local → Internal-link targets`).
- These feed the ranked `## Topics` list.

### Step D — SERP scan

Run `WebSearch` on **2–3 niche queries** in the site's primary language (informed by the niche from Step A, not the domain name).
- Confirm the content **format** that ranks for this niche (guide / listicle / comparison / how-to) — this informs `## Structure` and the editorial angle.
- Harvest **candidate article titles** for the `## Topics` list.
- **Volumes:** if DataForSEO MCP tools are available, use them to get real search volumes and label them as real. Otherwise label every volume figure `estimated` and note it in `gaps_flagged:`.

### Step E — Synthesize (one pass)

Write `profile.md` in the **same section layout as a `.redattore.md` config** so the pipeline reuses the identical contract. Produce these sections, in this order, every one populated from what you actually observed (never from the domain name):

- `# redattore site profile — <site name from content>`
- `## Identity & Voice` — niche + persona + tone, derived from page content (HARD RULE 1).
- `## Audience` — primary reader, knowledge level.
- `## Languages` — `Primary:` (detected site language) and `Also:` if the site is clearly multilingual.
- `## Structure` — word range, heading rules, the ranking format observed in Step D.
- `## Authors` — team/author names from Step B; `experience_claims: []` unless the site backs a specific claim.
- `## Fact-check & Compliance` — lens appropriate to the niche; `risk_level: medium` unless the niche clearly implies otherwise.
- `## SEO & Local` — `Domain: <domain>`, NAP-derived `Locality`/`Region`/`Country`, the `Schema:` type (`LocalBusiness` or a more specific subtype if warranted), title/meta/slug length defaults, and the real internal-link targets from Step C.
- `## Topics` — a **ranked** list, one bullet per candidate, in the config format `[wN · lang] Area: hint` (from Steps C + D, ordered strongest first).
- `## Few-shot Style Examples` — the verbatim brand quotes from Step B (the voice anchor).
- `## CTA` — contact email / phone / form URL from the NAP and contact page; CTA style.
- `## Output` — exactly:
  ```
  ## Output
  Mode: url
  Format: markdown
  ```
  (URL mode produces markdown deliverables; there is no store file to imitate.)
- `gaps_flagged:` — a short honest note of every inference made, e.g. `gaps_flagged: blog empty → voice inferred from marketing copy; volumes estimated (no DataForSEO); region inferred from address`.

**Save** the file to `~/.claude/redattore/profiles/<domain>.md` (the redattore guard permits writes under `~/.claude/redattore/`). Use the host-only `<domain>` (e.g. `www.kitchenclub.it.md`). After writing, report the saved path and a one-line summary of the niche + top topics back to the caller.
