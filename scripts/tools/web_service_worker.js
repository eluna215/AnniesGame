const scope = self.registration.scope;
const cachePrefix = `bloomville-offline:${scope}:`;
const cacheName = cachePrefix + "BUILD_REVISION";
const files = new Set(["BUILD_FILES"].map((name) => new URL(name, scope).href));
const index = new URL("index.html", scope).href;
const offlinePage = new URL("index.offline.html", scope).href;
const extraEmoji = new URL("NotoColorEmoji.ttf", scope).href;

self.addEventListener("install", (event) => {
  // A new build takes over only after the entire game is available offline.
  event.waitUntil((async () => {
    const cache = await caches.open(cacheName);
    try {
      await cache.addAll([...files].map((url) => new Request(url, { cache: "reload" })));
      const page = await cache.match(index);
      if (!(await page.text()).includes(cacheName.slice(cachePrefix.length))) {
        throw new Error("Bloomville's release changed during the download");
      }
    } catch (error) {
      await caches.delete(cacheName);
      throw error;
    }
    await self.skipWaiting();
  })());
});

self.addEventListener("message", (event) => {
  if (event.data === "bloomville-version") {
    event.source?.postMessage({ type: "bloomville-version", revision: cacheName.slice(cachePrefix.length) });
  }
});

self.addEventListener("activate", (event) => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names.filter((name) => name.startsWith(cachePrefix) && name !== cacheName)
      .map((name) => caches.delete(name)));
    await self.clients.claim();
  })());
});

self.addEventListener("fetch", (event) => {
  const { request } = event;
  if (request.method !== "GET") return;

  const url = new URL(request.url);
  url.search = "";
  const isGamePage = request.mode === "navigate" && (url.href === scope || url.href === index);
  const asset = isGamePage ? index : url.href;
  if (!files.has(asset) && asset !== extraEmoji) return;

  event.respondWith((async () => {
    const cache = await caches.open(cacheName);
    const cached = await cache.match(asset);
    if (cached) return cached;

    try {
      const response = await fetch(request);
      if (response.ok && asset === extraEmoji) {
        try {
          await cache.put(asset, response.clone());
        } catch {
          // The extra font can still be used when storage is full.
        }
      }
      return response;
    } catch (error) {
      const fallback = isGamePage && await cache.match(offlinePage);
      if (fallback) return fallback;
      throw error;
    }
  })());
});
