/* WOKE service worker: cache offline do app shell.
   Os dados do usuário ficam no localStorage e não passam por aqui.
   Ao alterar qualquer arquivo do app, aumente CACHE_VERSION.
   Ao trocar ícones, mude também o nome dos arquivos (ex.: icon-192-v4.png) e a lista abaixo,
   porque o Chrome guarda ícones por endereço. */
const CACHE_VERSION = 'woke-v13';
const SHELL = [
  './',
  './index.html',
  './manifest.json',
  './conversor.html',
  './icons/icon-192-v3.png',
  './icons/icon-512-v3.png',
  './icons/maskable-192-v3.png',
  './icons/maskable-512-v3.png',
  './icons/apple-touch-icon-v3.png',
  './icons/favicon-32-v3.png'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    // cache: 'reload' ignora o cache HTTP do navegador, para não guardar ícones/arquivos antigos
    caches.open(CACHE_VERSION)
      .then((c) => Promise.all(SHELL.map((u) => c.add(new Request(u, { cache: 'reload' })))))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k.startsWith('woke-') && k !== CACHE_VERSION).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== location.origin) return;

  // config.js: sempre da rede (para pegar a URL/chave nova), com cache só como reserva offline.
  if (url.pathname.endsWith('/config.js')) {
    event.respondWith(fetch(req).then((res) => { if (res && res.ok) { const c = res.clone(); caches.open(CACHE_VERSION).then((x) => x.put(req, c)); } return res; }).catch(() => caches.match(req).then((r) => r || new Response('', { headers: { 'Content-Type': 'text/javascript' } }))));
    return;
  }

  // Navegação: tenta a rede (pega versão nova) e cai para o cache se offline.
  if (req.mode === 'navigate') {
    event.respondWith(
      fetch(req)
        .then((res) => {
          const copy = res.clone();
          caches.open(CACHE_VERSION).then((c) => c.put('./index.html', copy));
          return res;
        })
        .catch(() => caches.match('./index.html').then((r) => r || caches.match('./')))
    );
    return;
  }

  // Demais arquivos do app: cache primeiro, rede como reserva.
  event.respondWith(
    caches.match(req).then((hit) => hit || fetch(req).then((res) => {
      if (res && res.ok) { const copy = res.clone(); caches.open(CACHE_VERSION).then((c) => c.put(req, copy)); }
      return res;
    }))
  );
});
