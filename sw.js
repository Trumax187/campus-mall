// Campus Mall service worker: keeps the app working fast and offline.
// Change VERSION whenever you upload a new index.html, so phones get the update.
const VERSION = "campus-mall-v38";
const CORE = ["./", "./index.html", "./manifest.json", "./icon-192.png", "./icon-512.png"];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(VERSION).then((c) => Promise.all(CORE.map((u) => c.add(u).catch(() => {})))).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== VERSION).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", (e) => {
  if (e.request.method !== "GET") return;
  const url = new URL(e.request.url);
  // Pages: try the network first so updates show, fall back to the saved copy offline.
  if (e.request.mode === "navigate") {
    e.respondWith(
      fetch(e.request)
        .then((r) => { if (!r.ok) return r; const copy = r.clone(); caches.open(VERSION).then((c) => c.put(e.request, copy)); return r; })
        .catch(() => caches.match(e.request).then((hit) => hit || caches.match("./index.html")))
    );
    return;
  }
  // Icons, fonts and other files: use the saved copy, fetch and save it the first time.
  if (url.origin === location.origin || url.hostname.endsWith("fonts.googleapis.com") || url.hostname.endsWith("fonts.gstatic.com") || (url.hostname.endsWith("supabase.co") && url.pathname.includes("/storage/v1/object/public/"))) {
    e.respondWith(
      caches.match(e.request).then((hit) => hit || fetch(e.request).then((r) => {
        if (!r.ok && r.type !== "opaque") return r; // never save an error page as if it were the photo
        const copy = r.clone(); caches.open(VERSION).then((c) => c.put(e.request, copy)); return r;
      }))
    );
  }
});
