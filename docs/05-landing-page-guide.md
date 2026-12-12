# Landing Page Growth & Maintenance Guide

> **Status:** Active (Created 2026-12-04 for `TASK-20261204-ta9`).
> **Companion docs:** [01-project-overview.md](01-project-overview.md) · [02-technical-architecture.md](02-technical-architecture.md) · [03-implementation-plan.md](03-implementation-plan.md) · [04-design-alignment.md](04-design-alignment.md)

## 1. Purpose & Public Scope Rule

`site/index.html` is the public-facing static landing page for **Presbyterian Hymns**, served at the root of GitHub Pages alongside the compiled Flutter Web app at `./app/`.

- **Shipped-only public rule:** `site/index.html` must describe **only shipped capabilities** verified in the current release (`pubspec.yaml`, `CHANGELOG.md`, `build/content-report.md`, and `tool/build_content.dart`). Never add "Coming Soon", "Roadmap", or unshipped feature promises to `site/index.html`.
- **Single-page modular architecture:** Keep `site/index.html` as a single scrolling page composed of modular `<section>` blocks (no tabbed module switching) using the existing Tailwind CDN setup and Nordic Chapel design tokens (`#f5f6f4`, `#eef0ec`, `#efece4`, `#2c3e50`, `#c29b48`).

---

## 2. Draft Growth Checklist (Future Features & Site Additions)

Track planned features, catalog expansions, and site improvements here. Move an item onto `site/index.html` **only after** it ships in a release.

### 2.1 Upcoming App Modules & Features
- [ ] **MIDI Accompaniment & Music Player Drawer (Phase 2):** Add a dedicated showcase section once SoundFont playback, verse tracking, and tempo controls ship.
- [ ] **English Responsive Readings:** Update the `#readings` module from Tagalog-only (`Tugunang Pagbasa`) to bilingual EN/TL once English responsive readings are added to `assets/db/hymns.db`.
- [ ] **Expanded Hymnal Corpus (520 EN / 380 TL + `content/extra/`):** Update catalog counts and add unnumbered liturgical canticles copy only when those texts are transcribed and built into `hymns.db`.
- [ ] **Dark Mode ("Vespers"):** Add a light/dark preview toggle or feature highlight once a dark theme ships in the Flutter app.
- [ ] **Native iOS App Store Build:** Add an App Store CTA alongside Android APK and Web App if a paid Apple Developer distribution channel is established.
- [ ] **Favorites, Setlists, Recents & Scripture/Theme Filters:** Add feature cards only if/when user collections ship.

### 2.2 Landing Page & Automation Improvements
- [ ] **Build-Time Catalog Stats Sync (Deferred Follow-up):** Generate a small JSON manifest from `tool/build_content.dart` (or `build/content-report.md`) and add a CI check verifying `site/index.html` counts stay in sync with `assets/db/hymns.db`.
- [ ] **Dedicated Subpages (Optional Future Split):** Only consider splitting out standalone subpages (e.g., `/chords/`, `/catechism/`, `/install/`) if `site/index.html` grows past 4+ full module showcases.
- [ ] **Automated QR Code Regeneration Helper:** If the canonical APK release URL ever changes, regenerate the inline static `<svg>` QR code (ISO/IEC 18004, dark modules on white quiet zone, zero external API calls).

---

## 3. Repeatable Module Showcase Pattern

When a new worship module ships in the app, add it to `site/index.html` using this repeatable pattern so visual rhythm, navigation, and UI consistency (`GUARD-009`) stay aligned.

### 3.1 Step-by-Step Checklist
1. **Pick a concise section `id`** (e.g., `id="creeds"`, `id="midi"`) and add `scroll-mt-20` so fixed-header anchor jumps clear the `h-20` navigation bar.
2. **Add a top navigation link** inside `<header><nav>` and a matching footer link under **Explore**.
3. **Add a Quick Stats card** in the Hero stats strip linking to `#<section-id>`.
4. **Alternate section backgrounds** cleanly between `bg-surface` (`#f5f6f4`) and `bg-surface-container-low` (`#eef0ec`).
5. **Use real, verified catalog content** in the preview mockup—never invent hymn numbers, meters, tune names, or chord voicings not present in `content/` or `raw_content/`.
6. **Follow `GUARD-009` UI conventions** in every mockup:
   - List/card numbers: plain bold `Space Grotesk` `32px` (`font-display-lg font-bold text-[32px] leading-none text-primary`) inside `w-11 h-12 flex items-center justify-center` — **no** background box, border, or `NO.`/`Q` prefix.
   - Bilingual switchers: segmented `English | Tagalog` pill (`bg-surface-container` `#e4e7e3` track, `bg-primary` `#2c3e50` active pill).
   - App card chrome: `rounded-xl border border-outline-variant overflow-hidden` with a `4px` (`h-1`) top bar (`bg-primary` `#2c3e50` for English / `bg-secondary-fixed` `#c29b48` for Tagalog parchment `#efece4`).
7. **Update `<title>` and `<meta name="description">`** in `<head>` to include the new module and verified counts.

### 3.2 Reusable Section HTML Skeleton

```html
<!-- MODULE NN: <MODULE TITLE> SHOWCASE -->
<section class="w-full px-4 sm:px-6 lg:px-12 py-20 bg-surface-container-low scroll-mt-20" id="<module-id>">
  <div class="max-w-7xl mx-auto">
    <div class="flex flex-col items-center text-center max-w-3xl mx-auto mb-14">
      <span class="font-subheading-meter text-subheading-meter text-secondary uppercase font-semibold tracking-widest">
        Module NN &bull; <Eyebrow>
      </span>
      <h2 class="font-display-lg-mobile sm:font-display-lg sm:text-display-lg text-primary mt-2">
        <Module Title>
      </h2>
      <p class="font-body-reading text-body-reading text-on-surface-variant mt-4">
        <1-2 sentence summary with exact shipped counts.>
      </p>
    </div>

    <div class="bg-surface-container-lowest rounded-2xl p-6 sm:p-8 lg:p-12 shadow-md">
      <div class="grid grid-cols-1 lg:grid-cols-12 gap-10 items-center">
        <!-- Narrative Column (lg:col-span-5) -->
        <div class="lg:col-span-5 flex flex-col">
          <div class="flex items-center gap-3 flex-wrap">
            <span class="px-3 py-1 rounded-full bg-secondary-container text-on-secondary-container font-label-badge text-label-badge uppercase">
              <Verified Count Pill>
            </span>
            <span class="px-3 py-1 rounded-full bg-surface-container text-on-surface-variant font-label-badge text-label-badge uppercase">
              12px&ndash;28px Text
            </span>
          </div>
          <h3 class="font-headline-title text-headline-title text-primary mt-4"><Subheading></h3>
          <p class="font-body-reading text-body-reading text-on-surface-variant mt-3"><Description></p>
          <ul class="mt-6 space-y-3 font-label-ui text-label-ui text-on-surface">
            <li class="flex items-start gap-2.5">
              <span class="material-symbols-outlined text-secondary text-[20px] shrink-0 mt-0.5">check_circle</span>
              <span><Shipped capability bullet></span>
            </li>
          </ul>
        </div>

        <!-- App Preview Card (lg:col-span-7) -->
        <div class="lg:col-span-7 bg-surface rounded-xl border border-outline-variant overflow-hidden shadow-sm">
          <div class="h-1 bg-primary w-full"></div>
          <div class="p-5 sm:p-6">
            <!-- GUARD-009 plain bold 32px Space Grotesk number + real catalog snippet -->
          </div>
        </div>
      </div>
    </div>
  </div>
</section>
```

---

## 4. Manual Stats Sync Checklist

> **Note:** Automated build-time catalog stats generation and CI manifest verification are intentionally deferred as a future follow-up. Whenever `content/`, `raw_content/`, or `assets/db/hymns.db` changes, run `dart run tool/build_content.dart`, read the updated counts in `build/content-report.md` and `tool/build_content.dart` output, and manually update every location below in `site/index.html`.

| Location in `site/index.html` | What to Verify / Update | Source of Truth |
| :--- | :--- | :--- |
| `<head>` `<meta name="description">` | EN/TL hymn counts, total ChordPro texts, readings count, catechism Q&A counts | `build/content-report.md`, `tool/build_content.dart` |
| Hero Subtitle & Quick Stats Strip | `173 EN / 115 TL` (`288` ChordPro texts), `57` readings (`571` lines), `107 EN & 107 TL` Q&As | `build/content-report.md`, `tool/build_content.dart` |
| `#hymns` Heading & Preview Cards | Hymn count labels (`Hymn 1 of 173`, `Himno 1 ng 115`, `115 Paired Hymns`) & Hymn #1 snippet if `001.cho` changes | `content/en/001.cho`, `content/tl/001.cho` |
| `#readings` Heading, Pill & Preview | Reading count (`57`), total lines (`571`), Reading #1 snippet if changed | `raw_content/Tagalog Responsive Readings.md` |
| `#catechism` Heading, Pill & Preview | Q&A counts (`107 EN / 107 TL`), Q1 EN/TL text, `Paunawa` review status (remove notice once Tagalog review completes) | `raw_content/Westminster Shorter Catechism.md` & Tagalog file |
| `#features` Card A | Catalog counts, paired vs `EN ONLY` hymn counts (`115` paired, `58` `EN ONLY`), validated chord total (`11,225`) | `build/content-report.md` |
| `#specifications` Card 2 | Offline bundled catalog summary counts | `build/content-report.md`, `tool/build_content.dart` |
| FAQ Card 2 & Footer Explore Links | Summary counts in FAQ answer and footer anchor labels | `build/content-report.md` |
| Release Fallback Tags (`.release-tag`, `.release-size`) & `#specifications` APK Size Card | Update fallback `v0.4.0` / `~59 MB` and verify the static `#specifications` APK size card matches the actual release APK size (the inline script auto-fetches latest release at runtime) | `pubspec.yaml`, GitHub Releases |
| Social Link Preview (`site/og-image.png` & `<head>` `og:*` / `twitter:*` in `site/index.html` and `web/index.html`) | Keep copy evergreen; if branding or Hymn #1 layout changes, run `python3 tool/generate_og_image.py` (`1200×630`, `< 250 KB`) and click **Scrape Again** in Meta Sharing Debugger after deploying to `main` | `tool/og_image_template.html`, `tool/generate_og_image.py`, `assets/images/app_logo.png` |

---

## 5. Deployment & Subpath Safety Notes

`.github/workflows/deploy-pages.yml` builds the site by copying `site/.` into `_site/` and placing the compiled Flutter Web app (`--base-href /presby-hymns/app/ --no-web-resources-cdn`) into `_site/app/` with `_site/.nojekyll`.

- **Always use relative paths** for local assets and the web app (exception: `<link rel="canonical">`, `og:url`, `og:image`, and `twitter:image` must remain absolute `https://james2898.github.io/presby-hymns/...` URLs as required by social crawlers):
  - Web App links: `href="./app/"` (never `/app/`).
  - Favicon link & header/footer icon: `./favicon.png` (copied from `web/favicon.png`, derived from `assets/images/app_logo.png`).
  - Internal section jumps: `#hymns`, `#readings`, `#catechism`, `#features`, `#installation-guide`, `#specifications`, `#download-box`, `#sources-license`.
- **Keep external QR APIs out of `site/index.html`:** The Download Box uses an inline static `<svg shape-rendering="crispEdges">` QR code encoding `https://github.com/James2898/presby-hymns/releases/latest/download/presby-hymns.apk` so it renders offline and never breaks on third-party service outages.
- **Local static preview (`GUARD-010`):** Test changes locally at both `375px` (mobile) and `1280px` (desktop) by serving `site/` statically:
  ```bash
  python3 -m http.server 8081 --directory site --bind 0.0.0.0
  ```
  Verify zero horizontal overflow (`document.documentElement.scrollWidth <= document.documentElement.clientWidth`), working internal anchors, and clean `./favicon.png` loading.
