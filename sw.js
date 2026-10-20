// Guarda a app no aparelho para abrir mesmo sem rede.
// Páginas: rede primeiro (apanha versões novas), cache se não houver rede.
// Pedidos ao Supabase nunca passam pela cache.
const CACHE = 'invcol-v1';
const FICHEIROS = ['./', 'index.html', 'manifest.webmanifest', 'logo.png', 'vendor/zxing.min.js', 'vendor/xlsx.full.min.js'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(FICHEIROS)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', e => {
  e.waitUntil(caches.keys()
    .then(ks => Promise.all(ks.filter(k => k.startsWith('invcol-') && k !== CACHE).map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});

self.addEventListener('fetch', e => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return;
  e.respondWith(
    fetch(e.request)
      .then(r => { const c = r.clone(); caches.open(CACHE).then(k => k.put(e.request, c)); return r; })
      .catch(() => caches.match(e.request, { ignoreSearch: true }))
  );
});
