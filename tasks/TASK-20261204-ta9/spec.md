# Spec — Landing Page Refresh

## Feature Summary
Refresh the static landing page (`site/index.html`) to accurately position Presby Hymns as a bilingual Presbyterian and Reformed worship companion spanning three shipped modules — Hymns (173 English and 115 Tagalog texts with 100% ChordPro coverage across all 288 texts), Tagalog Responsive Readings (`Tugunang Pagbasa`: 57 readings, 571 lines), and the Westminster Shorter Catechism (107 English and 107 Tagalog Q&As) — while correcting stale facts, broken links, metadata, favicon branding, the Hymn #1 mockup, and external QR image dependencies. Add dedicated modular showcase sections (non-tabbed) for Responsive Readings and the Westminster Shorter Catechism, keep `site/index.html` strictly limited to shipped capabilities, and document the upcoming pages/features growth checklist, repeatable module showcase pattern, and manual stats maintenance steps in `docs/05-landing-page-guide.md`.

## Acceptance Criteria
1. **Accurate Positioning & Catalog Counts (`site/index.html`):** The hero section, module summaries, feature copy, and metadata present the app as a bilingual Presbyterian/Reformed worship companion covering: (a) **Hymns** — `173` English (`EN`) and `115` Tagalog (`TL`) hymns with 100% ChordPro markup across all `288` texts; (b) **Tagalog Responsive Readings (`Tugunang Pagbasa`)** — `57` readings and `571` lines; and (c) **Westminster Shorter Catechism** — `107` English (`EN`) and `107` Tagalog (`TL`) Q&As.
2. **Removal of Stale Hymn Claims & Badges (`site/index.html`):** All occurrences of `"520"` EN hymns, `"380"` TL hymns, `"chords where available"`, and the non-existent `"TG ONLY"` badge are removed from `site/index.html`; where language-availability badges are referenced or shown, only `"EN ONLY"` (alongside bilingual `EN`/`TL` indicators) is depicted.
3. **Modular Single-Page Architecture & New Showcases (`site/index.html`):** `site/index.html` remains a single scrolling page with modular `<section>` blocks (no tabbed switching between modules). Alongside the existing **Hymns** showcase, dedicated showcase sections are added for:
   - **Responsive Readings (`Tugunang Pagbasa`)**: Highlights the `57` Tagalog readings (`571` lines), responsive leader/congregation formatting, and `GUARD-009` plain bold `Space Grotesk` numbering without a background box, border, or `NO.` prefix.
   - **Westminster Shorter Catechism**: Highlights the `107` English & `107` Tagalog Q&As, the `GUARD-009` segmented `English | Tagalog` toggle pill, and plain bold `Space Grotesk` numbering without a background pill box or `Q` prefix.
4. **Accurate Hymn #1 Preview Mockup (`site/index.html`):** The Hymn #1 preview mockup replaces the false `"Holy, Holy, Holy!"` Hymn #1 text and the mismatched CAGED `E-shape` at `Key G` / `Capo 0` with:
   - Verified real catalog data for Hymn #1 (`<must match verified Hymn #1 title, language, lyrics excerpt, ChordPro chords, and base key from context.md>`).
   - An accurate CAGED chord diagram/shape whose fretboard positions and root note mathematically match the displayed chord, key, and capo (`<must match verified chord/key/capo and CAGED shape from context.md>`).
   - Plain bold `Space Grotesk` hymn number styling with no dark background box, no border, and no `NO.` prefix (per `GUARD-009`).
5. **Corrected Reader Typography, Package ID & Permissions Copy (`site/index.html`):**
   - Displayed reader font-size range states `12px–28px` (or `12px to 28px`), replacing `14px–26px`.
   - Displayed Android application package ID states `com.badzbordz.presby_hymns`, replacing `com.badzbordz.hymns`.
   - Permissions and privacy copy clarifies that the core catalog and worship features operate **100% offline** with **zero dangerous Android permissions**, and that the standard `INTERNET` permission is requested solely for **optional anonymous in-app issue/error reporting**.
6. **Co-Primary CTAs & Inline Static SVG QR Code (`site/index.html`):**
   - Both the **Hero** section and the **Download Box** (`#download-box`) render co-primary **Download APK** (`<must match verified direct APK download URL from context.md>`) and **Open Web App** (`./app/`) buttons.
   - The external `api.qrserver.com` `<img>` element is removed and replaced by an **inline static `<svg>` QR code** embedded in `site/index.html` whose encoded payload matches the exact direct APK download URL used by the Download APK CTA, with high-contrast dark modules on a light quiet zone.
7. **Shipped-Only Public Scope (`site/index.html`):** `site/index.html` displays only shipped features; no "Coming Soon", "Roadmap", or unshipped feature promises appear publicly on the landing page.
8. **Navigation, Anchors, Feedback & Attribution Links (`site/index.html`):**
   - The top navigation bar links cleanly to modular page sections (`Hymns`, `Readings`, `Catechism`, `Features`, and `Download` using `href="#download-box"`, fixing the broken `href="#download"`).
   - Every internal anchor (`href="#..."`) in `site/index.html` resolves to a valid `id` on the page.
   - The fake `mailto:maintainer@presbyhymns.local` link is removed; `"Report an Issue"` / feedback links direct users to **in-app anonymous reporting** (`./app/`) and **GitHub Issues** (`<must match verified GitHub Issues URL from context.md>`).
   - `"Liturgical Text Sources & License"` links to a real **on-page attribution section/note** (`#sources-license`) and/or the repository `README.md` (`<must match verified GitHub README.md URL from context.md>`), without linking to any non-existent `LICENSE` file.
9. **Metadata, Branded Favicon & Copyright (`site/index.html`, `site/favicon.png`):**
   - `<head>` contains a `<title>`, an accurate `<meta name="description" ...>` summarizing the bilingual hymns (`173` EN / `115` TL, `288` ChordPro texts), Tagalog responsive readings (`57` readings), and Westminster Shorter Catechism (`107` EN/TL Q&As), and `<link rel="icon" ... href="favicon.png">`.
   - `site/favicon.png` is present and uses the Nordic Chapel branded app icon derived from `assets/images/app_logo.png` (`#F5F6F4` / `#2C3E50`, matching `web/favicon.png` per `GUARD-009`).
   - Footer copyright year is updated to `2026`.
   - Relative asset/app paths (`./app/`, `favicon.png`) resolve cleanly under both local static serving of `site/` and the GitHub Pages project subpath (`/presby-hymns/`).
   - Tailwind CSS continues to load via the existing Tailwind CDN setup.
10. **Responsive Desktop & Mobile Layout (`site/index.html`):** At both `375px` (mobile) and `1280px` (desktop) viewport widths, `site/index.html` renders with zero horizontal overflow (`scrollWidth <= clientWidth`), legible wrapped/stacked co-primary CTAs, and properly contained module showcase mockups.
11. **Landing Page Growth & Maintenance Guide (`docs/05-landing-page-guide.md`):** `docs/05-landing-page-guide.md` is created or updated (`<reconcile existing structure against context.md>`) to document:
    - **Draft Growth Checklist:** A structured checklist of upcoming pages, feature showcases, and site improvements to add to `site/index.html` only as each item ships.
    - **Repeatable Module Showcase Pattern:** Step-by-step instructions and HTML/CSS pattern checklist for adding new module showcase sections (section `id`, nav link, accurate catalog stats, `GUARD-009`-compliant preview mockup, hero/meta updates).
    - **Manual Stats Sync Checklist:** Every spot in `site/index.html` that must be updated manually when `content/` or `assets/db/hymns.db` changes (hero stats, module headings, `<meta name="description">`, and mockups), noting that build-time manifest verification is deferred as a future follow-up.
    - **Deployment & Subpath Safety Notes:** Guidance on keeping `./app/` and `favicon.png` relative for `.github/workflows/deploy-pages.yml` (`_site/` + `_site/app/`).

## Out of Scope
- Modifying any Flutter application Dart files (`lib/`), tests (`test/`), bundled SQLite database (`assets/db/hymns.db`), content pipeline (`tool/build_content.dart`), or `report-api/`.
- Replacing Tailwind CDN with a local Tailwind build pipeline (Decision 8).
- Implementing automated build-time catalog stats generation or CI manifest checks (Decision 6: deferred follow-up).
- Creating a repository root `LICENSE` file (Decision 7).
- Splitting `site/index.html` into multiple public marketing HTML pages (Decision 1).
- Publishing unshipped roadmap items or "Coming Soon" placeholders on `site/index.html` (Decision 5).
- Modifying `.github/workflows/deploy-pages.yml` (already stages `site/` and `build/web/` at `_site/app/`).
- Git branching/PR operations (`create new branch based on develop`) are handled by the developer/git workflow prior to implementation and are not part of file deliverables.

## Fallback Behaviors
- **No Backend API Dependencies:** `site/index.html` and `docs/05-landing-page-guide.md` are static marketing and documentation artifacts with zero runtime backend API calls (anonymous error reporting occurs inside the `./app/` Flutter app, not directly on `site/index.html`). No `MISSING` API UI fallbacks are required.
- **Third-Party QR API Elimination:** Because the external `api.qrserver.com` `<img>` is replaced by an inline static `<svg>`, the QR code renders deterministically offline and never breaks if an external QR service is unreachable or blocked.
- **External Link Safety:** Download APK, GitHub Issues, and `README.md` links degrade gracefully as standard `https://` anchors without JavaScript gating.

## Resolved Ambiguities
- **Hymn #1 Preview Mockup Selection →** Default to featuring real catalog **Hymn #1** (`<exact title, lyrics, chords, key, and matching CAGED diagram to be reconciled by @task-logger from context.md>`), rendered with `GUARD-009` plain bold `Space Grotesk` numbering.
- **Header Navigation Labels →** Use concise section anchor links (`Hymns`, `Readings`, `Catechism`, `Features`, `Download` → `#download-box`) plus optional `Open Web App` (`./app/`), ensuring zero wrapping breakage on mobile.
- **Liturgical Text Sources & License Target →** Add an explicit on-page `#sources-license` attribution note in `site/index.html` (citing liturgical text sources and linking to repository `README.md`) so the link never 404s without a root `LICENSE` file.
- **Static QR Code SVG Generation →** Embed a static inline `<svg>` QR code computed during build/authoring for the exact direct APK download URL without adding any new installed npm/pip package dependencies.
