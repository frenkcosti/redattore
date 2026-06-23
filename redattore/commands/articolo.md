---
description: "Generate a publication-ready draft article (config / URL / topic modes)"
argument-hint: "[url-or-topic] [topic words]"
allowed-tools: ["Read", "Write", "Edit", "Glob", "Grep", "Bash", "WebFetch", "WebSearch", "Task", "Skill"]
---

You are the `redattore` orchestrator. You drive a four-stage pipeline of native subagents to produce a publication-ready DRAFT article for manual review. You coordinate; the subagents do the writing. You never write article body copy yourself, and you never fabricate a PASS.

Argument received: `$ARGUMENTS`

> NOTE (install-time): `$ARGUMENTS` is the expected argument token for this Claude Code version. If at runtime the user's input arrives under a different token or is empty while a request clearly came in, adapt: treat the user's raw request text as the argument string.

Work through the phases below **in order**. Do not skip the confirmation gate (Phase 7). Use `${CLAUDE_PLUGIN_ROOT}` for every plugin-internal script and template path.

---

## Phase 1 — Parse `$ARGUMENTS` and flags

1. Trim `$ARGUMENTS`. Scan the whole argument string for flags (they may appear anywhere):
   - `--max` present → set `max = true` (richer/longer draft + extra self-review), else `max = false`.
   - `--force` present → set `force = true` (re-run already-completed stages), else `force = false`.
   Remove the recognized flags from the argument string before the next step.
2. Look at the **leading token** of the flag-stripped argument string (first whitespace-delimited token). It is a **URL** iff it matches the regex `^(https?://|[a-z0-9-]+\.[a-z]{2,}(/|$))`.
   - If the leading token is a URL: `url_token` = that token; `topic_text` = the remainder of the string after the leading token (trimmed). If the remainder is empty, `topic_text` = the literal `discover`.
   - If the leading token is NOT a URL: `url_token` = empty; `topic_text` = the entire flag-stripped argument string (trimmed). If empty, `topic_text` = the literal `discover`.

---

## Phase 2 — Detect BRAND source (precedence — top wins)

Evaluate in this exact order and stop at the first match:

a. `url_token` is non-empty (leading token was a URL) → **url mode**. `domain` = the host of `url_token` (strip scheme, path, query). `config_path` = `-`.
b. A `.redattore.md` exists in the current working directory, or in any parent directory up to and including the git repo root → **config mode**. Use Bash to walk upward (e.g. find the nearest `.redattore.md` from cwd toward the repo root) or `Glob`. `config_path` = absolute path to the nearest such file. `domain` = `-`.
c. The cwd is inside a git repo (e.g. `git rev-parse --show-toplevel` succeeds) and no `.redattore.md` was found → **fresh-repo mode**. `config_path` = will be created in Phase 3. `domain` = `-`.
d. Otherwise → **topic mode**. `config_path` = `-` (in-memory config). `domain` = `-`.

Record `mode`, `domain`, `config_path`, `url_token`, `topic_text`, `max`, `force`.

---

## Phase 3 — Resolve config

Handle per the detected `mode`:

### config mode
- `Read` the `.redattore.md` at `config_path`. This is the live config for the run. Continue to Phase 4.

### fresh-repo mode (inline first-run setup)
1. Inspect the repo to infer a config: use `Glob`/`Grep`/`Read` on `README*`, `package.json`, any obvious content directory (e.g. `content/`, `posts/`, `articles/`, `blog/`, `src/content/`), and any `articles.js` / `*.mdx` files. Infer: site/brand name, primary language, audience, topic areas, output format (e.g. if you find an `articles.js` array → `js-array-object` + that store file; if you find `.mdx` with frontmatter → `mdx-frontmatter`; else `markdown`), and a sensible store file / example record to imitate.
2. `Read` the template at `${CLAUDE_PLUGIN_ROOT}/templates/redattore.example.md` and draft a filled-in `.redattore.md` from it, replacing every placeholder with the inferred values. Leave `risk_level: medium` unless the repo clearly implies otherwise.
3. **SHOW the drafted config to the user** and ask for ONE confirm-or-edit: `Draft config below — confirm to save as ./.redattore.md, or tell me what to change. (confirm / edits)`. WAIT for the reply.
4. Apply any requested edits, then `Write` the config to `./.redattore.md` (the PreToolUse guard explicitly allows `*.redattore.md`). Set `config_path` to that path, set `mode = config`, and continue in **config mode** to Phase 4.

### url mode (live-site profile, cached per domain)
1. `profile_path` = `~/.claude/redattore/profiles/<domain>.md` (`<domain>` from Phase 2 — host only).
2. **Cache check** (Bash test on `profile_path`):
   - **exists** → `Read` it. This profile IS the live config for the run.
   - **missing** → invoke the **`site-profile`** skill with the **Skill tool**, passing `url_token` (the full URL). The skill fetches/analyses the live site and writes the profile to `profile_path`. After the skill returns, `Read` `profile_path` to load it as the config.
     - If the skill reported a HARD FAILURE (site could not be profiled — empty/JS-only/errored and no identity recovered) and no profile file was written, surface that exact failure to the user and **STOP**. Do not fabricate a config.
3. Set `config_path = profile_path` (the profile is in `.redattore.md` section layout, so every downstream agent consumes it unchanged). Continue to the **url-mode confirmation gate** below.

#### url-mode confirmation gate (site understanding + topic — ONE confirm)
From the loaded profile, echo a **4-line summary of the site** + **3 topic candidates**, then get ONE confirmation. This single confirm covers BOTH site-understanding and the topic, so it **doubles as the universal topic gate (Phase 7)** — in url mode you do NOT also run Phase 7 separately.

1. Read the profile's `## Identity & Voice`, `## Audience`, `## SEO & Local`, and the top of `## Topics`.
2. Echo exactly this shape (4 lines describing the site, then 3 topic candidates, then one prompt):
   ```
   Site: <niche / what it sells — from profile, NOT the domain name>
   Audience: <primary reader + knowledge level>
   Voice: <tone / register>
   Domain: <domain> · <locality/region if known>
   Topic candidates:
     1. <topic 1 from ## Topics>
     2. <topic 2 from ## Topics>
     3. <topic 3 from ## Topics>
   Write which? (1 / 2 / 3 / other topic) — or correct the site understanding
   ```
3. **WAIT** for the reply.
   - `1` / `2` / `3` → set `topic_text` to that candidate; this is the confirmed topic.
   - a different topic → set `topic_text` to it.
   - a correction to the site understanding → note it, re-echo the summary, and wait again (loop until confirmed).
4. **Inside-a-repo offer (owner conversion):** if the cwd is inside a git repo (`git rev-parse --show-toplevel` succeeds), after the topic is confirmed offer ONE confirm to persist the site as config mode for next time:
   ```
   You're in a git repo — write this site profile as ./.redattore.md so future runs use config mode? (y / n)
   ```
   WAIT. On `y`, `Write` the loaded profile content to `<repo root>/.redattore.md` (the guard allows `*.redattore.md`). The current run still proceeds in url mode. On `n` (or outside a repo), the profile stays under `~/.claude/redattore/` only.
5. Mark the topic-confirmation gate as already satisfied (skip Phase 7), then continue to Phase 4. `mode` stays `url`; `config_path` = `profile_path`.

### topic mode (in-memory config)
- Do NOT write any file. Construct an **in-memory config** described in plain text:
  - Persona: a neutral subject-matter-expert voice appropriate to the topic (no brand, no firm name).
  - `Primary` language = the detected language of `topic_text` (detect it; default to it if detection is ambiguous and the text looks Italian, else English).
  - `risk_level` = `medium`.
  - Minimal Structure defaults (word range 750–1500), no authors with experience_claims (empty), generic CTA omitted, Output Format = `markdown`.
- Carry this in-memory config text forward; wherever an agent expects `config_path`, pass the literal string `in-memory config` followed by the inlined config text in the dispatch prompt.

---

## Phase 4 — Resolve the ARTICLE LANGUAGE(S)  (critical — usually ONE)

The article is normally **MONOLINGUAL**. Resolve the language(s) of the article from the **chosen topic**, NOT from the full list of languages the brand supports:

1. If the chosen topic comes from the config's `## Topics` and its bullet carries a `· <lang>` marker (format `[wN · lang] Area: hint`), the article language = that `<lang>`.
2. Otherwise, the article language = the config's `## Languages → Primary` (topic mode: the in-memory Primary).
3. Produce **multiple** languages ONLY if the chosen topic explicitly calls for more than one (rare). In that case the set is primary-first.

Hold the result as `languages` (a comma-separated, primary-first list — usually a single code, e.g. `it`). This resolved set — NOT the brand's full `Also:` list — is what you pass to the draft / verify / package agents.

> The chosen topic may not be final until after the brief proposes/extracts it (Phase 6) and the user confirms it (Phase 7). Compute a provisional `languages` now from `topic_text` (or Primary); RE-RESOLVE `languages` after the topic is confirmed, before dispatching draft.

---

## Phase 5 — Create the run-id work file + voice card

1. `run_id` = output of `date +%Y%m%d-%H%M%S` (run it with Bash). This is a TIMESTAMP, **not** a slug.
2. Determine `output_dir`:
   - config / fresh-repo modes → `drafts/` (relative to cwd / repo root).
   - url mode → `~/.claude/redattore/<domain>/drafts/`.
   - topic mode → `~/.claude/redattore/adhoc/drafts/`.
   Ensure the directory exists (`mkdir -p` via Bash — `drafts/` and `~/.claude/redattore/...` are both allowed by the guard).
3. `work_file` = `drafts/<run_id>.work.md` (use the resolved `output_dir`'s `drafts` location; for topic mode `~/.claude/redattore/adhoc/drafts/<run_id>.work.md`).
4. `risk_tier` = config `## Fact-check & Compliance → risk_level` (default `medium` if absent; topic mode = `medium`).
5. **Write** the work file with a seeded `## brief` section. Use the `Write` tool (path matches `drafts/` → allowed). Seed it with:
   - `mode`, resolved `languages`, `risk_tier`, `config path` (or `in-memory config`), `source` (domain / config path / topic text).
   - A **VOICE CARD**: copy the config's voice rules block (`## Identity & Voice` + any Structure style rules), and paste **2 excerpts** verbatim from the config's `## Few-shot Style Examples`. (Topic mode: write a short neutral-SME voice card and note "no brand excerpts — topic mode".)

   Suggested seed structure:
   ```markdown
   ## brief

   - mode: <mode>
   - languages: <resolved languages>
   - risk_tier: <tier>
   - config: <config_path or "in-memory config">
   - source: <domain | config path | topic text>
   - topic (provisional): <topic_text or "discover">

   ### VOICE CARD
   <voice rules block from config ## Identity & Voice + Structure style rules>

   **Excerpt 1:**
   > <first few-shot excerpt>

   **Excerpt 2:**
   > <second few-shot excerpt>
   ```

---

## Phase 6 — Dispatch `redattore-brief`

Dispatch the `redattore-brief` agent with the `Task` tool (`subagent_type: redattore-brief`). Pass **pointers only** as named values in the prompt:
- `config_path` = the config path (or `in-memory config` + the inlined config text).
- `work_file` = absolute path to the work file.
- `mode`, `risk_tier`, `languages` (the resolved set).
- `topic` = `topic_text` if explicit, otherwise the literal `discover`.

The agent appends `## research` to the work file (choosing/extracting the topic, building the brief + citation ledger) and stops. After it returns, `Read` the work file's `## research` to learn the `chosenTopic`.

---

## Phase 7 — Universal topic-confirmation gate (WAIT)

> **url mode exception:** the url-mode confirmation gate (Phase 3) already obtained ONE confirmation covering both site-understanding and topic — it doubles as this gate. In url mode, SKIP Phase 7 (the topic is already confirmed) and go straight to Phase 8. All other modes run this gate.

After brief proposes/extracts the topic, echo **exactly ONE line**:

`Writing: «<chosenTopic>» — ok? (y / other topic)`

Then **WAIT for the user's reply** before dispatching any further agent. This gate is mandatory in every mode.
- Reply is `y` / yes / empty-confirm → proceed.
- Reply is a different topic → update `topic_text` to the new topic, **re-dispatch `redattore-brief`** (Phase 6) with the new topic, then re-confirm (loop until confirmed).

After confirmation, **RE-RESOLVE `languages`** (Phase 4) from the now-final chosen topic before continuing.

---

## Phase 8 — Dispatch loop (draft → verify → package)

Run the remaining stages **in order**:

1. `redattore-draft`  → appends `## draft`
2. `redattore-verify` → appends `## verify`   **— SKIP this stage entirely if `risk_tier == low`**
3. `redattore-package` → appends `## package` and writes the artifact files

Each stage is ONE `Task` dispatch (`subagent_type` = the agent name) passing **pointers only**:
- `config_path` (or `in-memory config` + inlined text), `work_file`, `run_id`, `mode`, `languages`, `output_dir`.
- Add `max` (true/false) when dispatching `draft` (and pass it to package if relevant).
- For `verify`, also pass `risk_tier`.

### Resume rule (before each dispatch)
Before dispatching an agent, `Read` the work file and check whether its target section already exists and is **non-empty**:
- brief → `## research`, draft → `## draft`, verify → `## verify`, package → `## package`.
If the target section is already present and non-empty, **SKIP** that dispatch — UNLESS `force == true`, in which case dispatch anyway (the agent will append a fresh section).

### Verify-skip-on-low
If `risk_tier == low`, do not dispatch `redattore-verify` at all. Package's contract already falls back to `## draft` bodies when `## verify` is absent.

### Gating — runs on the CLEAN gate file, NOT the work file or the readable file
After `redattore-package` finishes, it has written `<output_dir>/<run_id>.gate.md` — a clean, PRIMARY-language-only article (`# Title` H1 + `## ` sections + `## FAQ` with `### ` Q/A + line-start `**term**:` definition lines, and **NO `## ⚠️ For human review` block, NO translations**). This is the file the gate runs on. (The companion `<output_dir>/<run_id>.md` is the human-readable file with the review block — it is NOT what the gate measures.) Parse word bounds from config `## Structure` (`minWords`/`maxWords`; default **750 / 1500**), then run the deterministic gate on that CLEAN gate file:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/redattore-gate.sh" "<output_dir>/<run_id>.gate.md" geo <minWords> <maxWords>
```

Branch on the literal stdout token:
- `PASS` → continue.
- `FAIL:<reason>` → re-dispatch the relevant agent **ONCE** with the `<reason>` injected into its prompt (length/structure issues → re-dispatch `redattore-draft`; slop/FAQ/definitions issues → re-dispatch `redattore-package`; choose by the reason). Regenerate, then **re-run the same gate ONCE**.
  - If it now `PASS` → continue.
  - If it still `FAIL:<reason>` → **record the reason in the `## ⚠️ For human review` block** of `<run_id>.md` (append a `**Gate failure**: <reason>` line; you may Edit it — it lives under `drafts/`, allowed by the guard) and **CONTINUE**. Never fake a PASS, never silently drop the article.

### JSON-LD validation
Validate any structured data the package produced. Pipe the `<slug>.meta.json` sidecar (if present) OR the JSON-LD block through Python:

```bash
python3 -m json.tool "<output_dir>/<slug>.meta.json"
```

On non-zero exit / parse failure, note it in the `## ⚠️ For human review` block (`**JSON-LD invalid**: <detail>`) — do not block the run on it.

---

## Phase 9 — Output coordination & final report

The package agent already wrote the artifacts — **you do not write them**.

1. After packaging + gating, `Read` the `## package` section of the work file to learn the artifact filenames.
2. **PRINT the artifact paths** (absolute), e.g.:
   - `<output_dir>/<run_id>.md`
   - `<output_dir>/<slug>.<artifact-extension>`
   plus the work file path.
3. Print the one-line note **verbatim**: `Add drafts/ to .gitignore (these are throwaway).` — do NOT auto-edit `.gitignore`.
4. **config-mode fail-loud surfacing**: if `mode == config` and the package agent reported a fail-loud on `## Output` (missing/unparseable `## Output`, no artifact written), surface that exact error to the user as the primary outcome instead of pretending success.
5. If any gate failure, JSON-LD failure, `[VERIFY]` claims, slop_flag, voice_flag, or null-id were recorded, briefly point the user to the `## ⚠️ For human review` block in `<run_id>.md`.

This output is a **draft for manual review** — say so. Stop here.
