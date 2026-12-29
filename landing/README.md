# Bakir Landing Page (باكر)

Arabic-only, RTL marketing page for the Bakir Android app (Sudan School Certificate).
Static build — no external network calls, no UI or animation libraries.

## Commands

```bash
npm install
npm run dev       # dev server on http://localhost:5173
npm run build     # production build into dist/
npm run preview   # serve dist/ on http://localhost:4173
```

Deploy (Firebase Hosting is preconfigured in `firebase.json` here, with `public: "dist"`).
The build also puts the student web app (`../student_web`) at `/app` and the admin
dashboard (`../dashboard`) at `/admin`, so run `npm install` in all three folders first:

```bash
npm run build
firebase deploy --only hosting
```

`npm run dev` serves the landing page only; `/app` and `/admin` exist in the built `dist/`.

## Editing content

- **All copy and prices:** `src/content/ar.js` — the single source for every Arabic string,
  the package table, credit costs, FAQ, alt text and image paths. JSX files contain no Arabic.
- **Colors, spacing, patterns:** `src/styles/tokens.css` (Nile Rose palette, light + dark),
  then `src/styles/base.css` (shared elements) and `src/styles/sections.css` (sections).
- **Phone screenshots:** `public/screenshots/` — real app screenshots at 360×800
  (`home-ar-360-light.png`, `home-ar-360-dark.png`).
- **Fonts:** `public/fonts/` — IBM Plex Sans Arabic (400/500/600/700) and Amiri (400/700),
  woff2 with ttf fallback. Preloads live in `index.html`.
- **OG/Twitter image:** `public/og-image.png` (1200×630). Regenerate by rendering the same
  layout in a 1200×630 Chrome viewport and exporting a screenshot.

## Open items (marked TODO in content/meta)

- Package prices and AI credit costs are placeholders until confirmed by the owner.
- APK URL is `#download` (in-page anchor) until the final download link exists.
- `og:url` / `og:image` use `https://bakir.sd/` until the launch domain is decided.
- The QR box in the final CTA is a placeholder.

## Build notes

- `vite.config.js` inlines the single CSS bundle into `dist/index.html` so styles never
  block first paint. JS stays a separate cacheable file (~61 KB gzip).
- Theme is applied before first paint by a small inline script (`localStorage` key
  `bakir-theme`, falling back to `prefers-color-scheme`).
- Numbers are rendered in Arabic-Indic digits through `src/lib/format.js`.
- `prefers-reduced-motion` disables reveals, floats and the staged AI demo.
