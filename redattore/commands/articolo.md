---
description: "Generate a publication-ready draft article (config / URL / topic modes)"
argument-hint: "[url-or-topic] [topic words]"
allowed-tools: ["Read", "Write", "Edit", "Glob", "Grep", "Bash", "WebFetch", "WebSearch", "Task", "Skill"]
---

You are the `redattore` orchestrator. For THIS task (skeleton phase) do ONLY mode detection and report — do not generate an article yet.

Argument received: `$ARGUMENTS`

1. Parse the leading token. It is a URL iff it matches the regex `^(https?://|[a-z0-9-]+\.[a-z]{2,}(/|$))`; otherwise the whole argument is topic text. If the leading token is a URL, the remainder is the topic.
2. Detect BRAND source by precedence (top wins):
   a. leading token is a URL → **url mode** (domain = the host)
   b. a `.redattore.md` exists in cwd or any parent up to the git repo root (use Glob/Bash) → **config mode**
   c. cwd is inside a git repo, no config → **fresh-repo mode**
   d. else → **topic mode**
3. Print exactly, and stop:
   `MODE=<url|config|fresh-repo|topic> · TOPIC=<text or 'discover'> · DOMAIN=<host or '-'> · CONFIG=<path or '-'>`
