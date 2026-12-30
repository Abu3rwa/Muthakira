# Bakir student web app

The React version of `student_app`. It shares the Flutter app's texts, colours, type and fonts.

- `npm install`, then `npm run dev:fake` to try every screen with sample data, or `npm run dev` with the API on port 4000.
- Books, reading progress, card review dates and downloaded files are kept in the browser (IndexedDB, `src/core/idb.js`). The server has no copy of a student's reading progress or card reviews, so they stay in that browser.
- Cards come back on the phone app's schedule (`src/features/cards/srs.js`, the same rules as `srs.dart`). Writing, importing and generating cards, and the tutor, are only in the phone app.
- `npm test` runs the tests. One of them fails when the Flutter texts or colours change: run `npm run sync` to copy them again.
- `npm run build` makes the site in `dist/`. `VITE_API_BASE` sets the API address.
- Live, it is served at `https://bakir.web.app/app`: `npm run build` in `../landing` builds it there, and `firebase deploy --only hosting` in `../landing` publishes it.

Before the site can talk to the live API, the API needs `WEB_ACTIVITIES_ENABLED=true` and this site's address in `CORS_ORIGINS`. The web host must send every unknown path to `index.html`.
