// Ganti angka versi setiap kali isi aplikasi diperbarui, agar HP user mengambil versi baru.
const VERSI = "bantuan-it-v10";
const FILES = ["./", "index.html", "manifest.json", "icon-192.png", "icon-512.png", "icon-maskable.png"];
self.addEventListener("install", e => { e.waitUntil(caches.open(VERSI).then(c => c.addAll(FILES))); self.skipWaiting(); });
self.addEventListener("activate", e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== VERSI).map(k => caches.delete(k)))));
  self.clients.claim();
});
// Utamakan versi terbaru dari internet; bila offline, pakai simpanan.
self.addEventListener("fetch", e => {
  if (e.request.method !== "GET") return;
  // hanya file aplikasi sendiri yang disimpan (tes kecepatan & link luar tidak ikut)
  if (new URL(e.request.url).origin !== self.location.origin) return;
  e.respondWith(
    fetch(e.request).then(r => { const c = r.clone(); caches.open(VERSI).then(x => x.put(e.request, c)); return r; })
      .catch(() => caches.match(e.request).then(r => r || caches.match("index.html")))
  );
});
