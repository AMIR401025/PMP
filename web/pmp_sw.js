'use strict';

const CACHE_PREFIX = 'pmp-offline-';
const FALLBACK_VERSION = 'v1';

async function loadPrecacheManifest() {
  try {
    const manifestUrl = new URL('pmp_precache.json', self.location.href).href;
    const res = await fetch(manifestUrl, { cache: 'no-store' });
    if (!res.ok) return null;
    return await res.json();
  } catch (_) {
    return null;
  }
}

self.addEventListener('install', (event) => {
  event.waitUntil(
    (async () => {
      const manifest = await loadPrecacheManifest();
      const version = manifest?.version || FALLBACK_VERSION;
      const cacheName = `${CACHE_PREFIX}${version}`;
      const cache = await caches.open(cacheName);

      const files = Array.isArray(manifest?.files) && manifest.files.length > 0
        ? manifest.files
        : ['./', 'index.html', 'manifest.json', 'favicon.png', 'flutter_bootstrap.js', 'main.dart.js'];

      await Promise.all(
        files.map(async (file) => {
          try {
            const fullUrl = new URL(file, self.location.href).href;
            const res = await fetch(fullUrl, { cache: 'reload' });
            if (res && res.ok) {
              await cache.put(fullUrl, res);
            }
          } catch (_) {
            // Skip individual optional asset fetch failure during install
          }
        })
      );

      await self.skipWaiting();
    })()
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      const manifest = await loadPrecacheManifest();
      const activeName = `${CACHE_PREFIX}${manifest?.version || FALLBACK_VERSION}`;
      const keys = await caches.keys();
      await Promise.all(
        keys
          .filter((key) => key.startsWith(CACHE_PREFIX) && key !== activeName)
          .map((key) => caches.delete(key))
      );
      await self.clients.claim();
    })()
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;

  event.respondWith(
    (async () => {
      const cached = await caches.match(req.url, { ignoreSearch: true });
      if (cached) return cached;

      try {
        const networkRes = await fetch(req);
        if (networkRes && networkRes.ok) {
          const keys = await caches.keys();
          const activeKey = keys.find((k) => k.startsWith(CACHE_PREFIX)) || `${CACHE_PREFIX}${FALLBACK_VERSION}`;
          const cache = await caches.open(activeKey);
          cache.put(req.url, networkRes.clone());
        }
        return networkRes;
      } catch (_) {
        if (req.mode === 'navigate') {
          const indexUrl = new URL('index.html', self.location.href).href;
          const fallback = await caches.match(indexUrl, { ignoreSearch: true });
          if (fallback) return fallback;
        }
        return new Response('Offline', { status: 503, statusText: 'Offline' });
      }
    })()
  );
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientsList) => {
      for (const client of clientsList) {
        if ('focus' in client) return client.focus();
      }
      if (self.clients.openWindow) {
        return self.clients.openWindow('./');
      }
    })
  );
});
