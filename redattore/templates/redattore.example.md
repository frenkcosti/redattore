# redattore config — <site-name>

## Identity & Voice
<!-- Who writes (firm type, name, city), what tone (e.g. "professional but accessible"), what voice rules (perspective: neutral expert / firm guiding the reader / consultant), and any language register notes. -->

## Audience
<!-- Primary reader: who they are and what they're looking for. Secondary reader if any. Legal/technical knowledge level (none / base / intermediate / advanced) and any implications for how content should be pitched. -->

## Languages
Primary: <code>
Also: <codes>
<!-- Primary drives the main draft; Also lists additional output languages. These values are used by Draft, Verify, and GEO agents. -->

## Structure
<!-- Length range in words. Heading rules (e.g. single H1, ≥3 H2). Markdown style (bold usage, table usage, lists). Mandatory elements (practical examples, legal references, CTA). Style rules (narrative opening, prose-first, precise citations, updated figures, mechanism explained step-by-step, thematic CTA, disclaimer line). -->

## Authors
<!-- One bullet per author: Name — areas of practice. -->
experience_claims: []
<!-- List only real first-person experience claims the site can back up (e.g. "handled 200+ cases"). Leave empty if none. -->

## Fact-check & Compliance
<!-- Lens: legal|claims|medical|financial|... — sets which checklist the reviewer applies.
risk_level: high|medium|low — controls how aggressively the reviewer flags issues.
Free-text verification rules: what must be cited, what must be verified against primary sources, what phrases are forbidden, anti-hallucination instructions, disclaimer requirements. -->

## SEO & Local
<!-- Domain: <url> · Locality: <city> · Region: <region> · Country: <country>
Schema type (e.g. LegalService, MedicalBusiness, LocalBusiness).
Title character range, meta description character range, slug max length.
Internal-link targets: list of key site paths to link from articles when relevant. -->

## Topics
<!-- One bullet per topic area. Format: [wN · lang] Area name: hint text.
wN = weight (w1 = normal frequency, w2 = double frequency).
lang = primary language for this topic (it / en / fr / ...).
The hint is passed to the draft agent — be specific about what subtopics to cover and who the target reader is. -->

## Few-shot Style Examples
<!-- Two or more real excerpts from published content — these are the voice anchor for the draft agent.
Paste as blockquotes. Each should demonstrate the opening style, prose density, citation format, and CTA approach expected in every article. -->

## Output
Format:
Store file:
Example to imitate:
Language→key map:
ID rule:
<!-- Format: how the output should be structured (e.g. js-array-object, json, markdown-frontmatter).
Store file: relative path where generated content is saved.
Example to imitate: which existing record in that file the agent should use as a structural reference.
Language→key map: how language codes map to output keys (e.g. it→.it, en→.en).
ID rule: how to assign a new ID (e.g. current max id + 1, uuid, timestamp). -->
