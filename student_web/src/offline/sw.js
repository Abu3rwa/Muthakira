/**
 * Keeps the app itself on the device, so it opens without a connection. It
 * never touches the server's answers: those live with the screens that use them.
 */
const PREFIX = 'bakir-app-';
const NAME = `${PREFIX}__VERSION__`;
const FILES = ['__FILES__'];
const BASE = '__BASE__';

self.addEventListener('install', (event) => {
  event.waitUntil(caches.open(NAME)
    // Straight from the network: a stale browser copy must not be frozen in.
    .then((cache) => cache.addAll(FILES.map((file) => new Request(file, { cache: 'reload' }))))
    .then(() => self.skipWaiting()));
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    // The version before this one stays: a tab opened on it may still need its files.
    const old = (await caches.keys()).filter((name) => name.startsWith(PREFIX) && name !== NAME);
    await Promise.all(old.slice(0, -1).map((name) => caches.delete(name)));
    await self.clients.claim();
  })());
});

/** A new version when the network answers in time, the kept page otherwise. */
async function page(request) {
  const kept = await caches.match(BASE, { cacheName: NAME });
  if (!kept) return fetch(request);
  const patience = new Promise((done) => { setTimeout(() => done(null), 4000); });
  const fresh = await Promise.race([fetch(request).catch(() => null), patience]);
  return fresh?.ok ? fresh : kept.clone();
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin || url.pathname.startsWith('/api/')) return;
  if (request.mode === 'navigate') event.respondWith(page(request));
  else if (['assets/', 'fonts/', 'icons/'].some((folder) => url.pathname.startsWith(BASE + folder))) event.respondWith(caches.match(request).then((kept) => kept ?? fetch(request)));
});
