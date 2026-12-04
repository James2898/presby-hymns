# PBI-20261204 — Landing Page Refresh & Future-Feature Growth Checklist

- **Saved:** 2026-12-04
- **Source:** Pasted PBI text (+ settled `/design-grill` decisions from 2026-12-04)

---

## PBI (verbatim)

```text
i want to update the landing page with correct facts, updating hte stale data, and draft me list to add as we add new pages and feartures
```

Settled `/design-grill` answers (verbatim):

```text
1. ok
2. for the no. 3 add new section instead of tab for the new, all ok
```

---

## Analysis

### Settled Design Decisions (from `/design-grill` 2026-12-04)

| # | Decision | Settled Answer |
|---|---|---|
| 1 | Page architecture | Single scrolling page (`site/index.html`) with modular sections |
| 2 | Positioning & hero copy | Bilingual Presbyterian/Reformed worship companion covering Hymns, Responsive Readings, and Westminster Shorter Catechism |
| 3 | New module showcases | Add dedicated showcase section(s) (not tabs) for Responsive Readings (*Tugunang Pagbasa*) and Westminster Shorter Catechism, and repeat that pattern for future pages/features |
| 4 | Primary CTAs & QR code | Co-primary **Download APK** and **Open Web App** buttons; keep QR code |
| 5 | Public roadmap vs shipped-only | Show only shipped features publicly on `site/index.html`; keep the upcoming growth checklist in repo docs |
| 6 | Catalog stats maintenance | Manual HTML updates for this pass; build-time manifest/check deferred as a follow-up |
| 7 | Feedback & license links | Point "Report an Issue" to the Web App (`./app/`) + GitHub Issues; link "Sources & License" to a real section or `README.md` |
| 8 | External assets | Keep Tailwind CDN for now; replace `api.qrserver.com` QR image with an inline static SVG QR code |

---

### Acceptance Criteria

#### Factual Accuracy & Stale Data Cleanup
- [ ] Hero badge, headline, and subtitle position the app as a bilingual Presbyterian/Reformed worship companion covering **173 English & 115 Tagalog hymns**, **57 Tagalog Responsive Readings (*Tugunang Pagbasa*)**, and the **Westminster Shorter Catechism (107 EN & 107 TL Q&As)**.
- [ ] All stale hymn counts (`520 hymns`, `380 hymns`) and outdated phrasing (`chords where available`, `TG ONLY` badge) are removed from `site/index.html` and replaced with verified v0.4.0 facts (**173 English & 115 Tagalog hymns**, 100% ChordPro-annotated across all 288 texts, `EN ONLY` badge for untranslated English hymns).
- [ ] Font size range in the features/specs copy reads **`12px–28px`** (matching `lib/features/reader/providers/reader_providers.dart` and the Readings/Catechism readers) instead of `14px–26px`.
- [ ] Android package metadata displays **`com.badzbordz.presby_hymns`** (matching `android/app/build.gradle.kts`) instead of `com.badzbordz.hymns`.
- [ ] Permissions / offline copy accurately reflects `android/app/src/main/AndroidManifest.xml`: 100% offline core catalog with no dangerous permissions, while clarifying that standard `INTERNET` access is used solely for optional anonymous in-app issue reporting. (derived)
- [ ] Hymn preview mockup uses verified catalog data (either actual Hymn #1 *Doxology* / *Ang Ama ay Papurihan* or another real numbered hymn from `content/en/` & `content/tl/` with its true key, lyrics, and accurate CAGED shape for Key/Capo 0) and reflects the app's plain bold number convention. (derived)

#### New Dedicated Module Showcase Sections
- [ ] `site/index.html` includes a dedicated **Tagalog Responsive Readings (*Tugunang Pagbasa*)** showcase section displaying its real capabilities (57 readings / 571 lines, leader/people/all role-formatted layout, diacritic-insensitive search, `12px–28px` text sizing, sequential navigation, offline storage) with a realistic visual preview card.
- [ ] `site/index.html` includes a dedicated **Westminster Shorter Catechism (EN & TL)** showcase section displaying its real capabilities (107 questions in English and Tagalog, EN/TL segmented switcher, collapsible Scripture Proofs drawer, Tagalog translation under-review notice, search, `12px–28px` text sizing) with a realistic visual preview card.
- [ ] The Features grid and FAQ section are updated to cover Responsive Readings, Westminster Shorter Catechism, the Web App (`./app/`), and **Anonymous In-App Error Reporting** (`⋮ → Report a problem` and Home screen entry point).

#### Broken Links, Metadata & Assets
- [ ] Header `"Download APK"` anchor links to `#download-box` (fixing the broken `#download` link). (derived)
- [ ] `site/index.html` includes a proper `<title>` tag, `<meta name="description">`, and branded favicon (reusing `web/favicon.png` or copying it to `site/favicon.png` so both local preview and GitHub Pages work). (derived)
- [ ] Footer replaces the invalid `mailto:maintainer@presbyhymns.local` link and dead `href="#"` `"Liturgical Text Sources & License"` link with working destinations, updates the `"Send Feedback"` CTA so label and target match (Web App in-app reporting / GitHub Issues), and updates the copyright year to `2026`. (derived)
- [ ] The download box QR code is rendered as an **inline static SVG** (removing the external `https://api.qrserver.com/...` dependency) and encodes the verified download URL. (derived)
- [ ] Co-primary **Download APK** and **Open Web App (`./app/`)** CTAs remain prominent in both the hero and download sections, preserving the dynamic `fetchLatestRelease()` script and `v0.4.0` fallback. (derived)

#### Growth Checklist Documentation
- [ ] A durable, repeatable landing-page growth checklist document is added in `docs/` (e.g., `docs/05-landing-page-guide.md`) documenting:
  - The section template for adding future pages/modules to `site/index.html`.
  - The per-release update checklist (hero counts, feature card slot, dedicated showcase section, FAQ/permissions check, fallback version sync).
  - Planned/candidate future modules to track as they ship (not published as "Coming Soon" on `site/index.html`).

---

### Scope & Out-of-Scope

- **In scope:**
  - Updating `site/index.html` (and adding `site/favicon.png` if needed for local static preview) with accurate v0.4.0 facts, dedicated Responsive Readings & Westminster Shorter Catechism showcase sections, fixed links/metadata, and inline static SVG QR code.
  - Creating a repo doc checklist (e.g., `docs/05-landing-page-guide.md`) for updating the landing page as new pages and features ship.
  - Verifying the updated landing page renders cleanly on desktop and mobile viewports with zero broken anchor links or console errors.
- **Out of scope:**
  - Any Flutter app code, Drift database schema, or content DB (`assets/db/hymns.db`) changes.
  - Splitting `site/index.html` into multiple HTML routes or introducing a static site generator / build-time Tailwind pipeline.
  - Automated CI/build-time injection of catalog stats into `site/index.html` (deferred to a follow-up task).
  - Publishing unshipped "Coming Soon" promises on `site/index.html`.
  - Creating a `v*` release tag or deploying outside the normal `develop` → `main` PR flow.

---

### Ambiguities & Risks

1. **No `LICENSE` file in repository root:** Verified that no `LICENSE` file currently exists in the repo. Linking `"Liturgical Text Sources & License"` in the footer should either point to `README.md` (or a new `#sources` / attribution note on the page) rather than a 404 GitHub `LICENSE` URL.
2. **Hymn Preview Mockup choice:** Real Hymn #1 is *Doxology* (4 lines, very short). The implementer should decide whether to showcase actual Hymn #1 (*Doxology* / *Ang Ama ay Papurihan*) or a slightly fuller bilingual hymn from `content/en/` & `content/tl/` with its exact real number, key, and chords so the mockup remains visually balanced AND 100% truthful.
3. **Inline SVG QR target URL:** Confirm during implementation whether the inline static SVG QR code keeps pointing to the direct Android APK (`https://github.com/James2898/presby-hymns/releases/latest/download/presby-hymns.apk`) or the GitHub Pages landing/web app URL (`https://james2898.github.io/presby-hymns/app/`). Default: keep the direct APK URL to match the existing `"Scan to Download APK"` caption.
4. **Top navigation bar density:** Adding dedicated sections for Responsive Readings and Catechism may call for adding a `"Worship Modules"` or `"Readings & Catechism"` link in the header nav without overflowing the `xl:flex` pill bar.
5. **Tailwind CDN & offline/privacy framing:** Keeping `cdn.tailwindcss.com` and Google Fonts on the marketing landing page is fine, but copy should be careful to state that the **app itself** is 100% offline with zero tracking (rather than implying the GitHub Pages landing page makes zero third-party font/CDN requests).

---

### Codebase-Aware Notes

- **Primary file to edit:**
  - `site/index.html` — single-page landing site staged to `/` by `.github/workflows/deploy-pages.yml` alongside `build/web/` at `/app/`.
- **Assets to reuse (verified existing):**
  - `web/favicon.png` — Nordic Chapel branded favicon (`4,934` bytes), can be copied to `site/favicon.png` (or referenced via `./app/favicon.png`).
  - `assets/images/app_logo.png` — Draft 1 app branding mark.
- **Truth sources to keep copy aligned with (read-only references):**
  - `pubspec.yaml` — current version `0.4.0+4`.
  - `CHANGELOG.md` — full v0.4.0 feature list (Responsive Readings, Westminster Shorter Catechism, Anonymous Error Reporting, Flutter Web deployment).
  - `android/app/build.gradle.kts` — `applicationId = "com.badzbordz.presby_hymns"`.
  - `android/app/src/main/AndroidManifest.xml` — `<uses-permission android:name="android.permission.INTERNET" />`.
  - `content/en/001.cho` & `content/tl/001.cho` — real Hymn #1 (*Doxology* / *Ang Ama ay Papurihan*, Key of G).
  - `raw_content/Tagalog Responsive Readings.md` — real text for the Responsive Readings preview card.
  - `raw_content/Westminster Shorter Catechism.md` & `raw_content/Tagalog Westminster Shorter Catechism.md` — real Q1 text & Scripture Proofs for the Catechism preview card.
  - `lib/features/reader/providers/reader_providers.dart` — verified `12.0`–`28.0` font size bounds.
  - `.github/workflows/deploy-pages.yml` — confirms `cp -r site/. _site/` copies any added files in `site/` automatically without workflow changes.
- **Net-new doc to create:**
  - `docs/05-landing-page-guide.md` — follows the existing numbered `docs/01-` through `docs/04-` naming convention in `docs/`.
