const EMAIL = "elliskim0114@gmail.com";
const DREAMS = ["I'm a reader", "I'm a product designer", "I'm a founder", "I'm a public speaker", "I'm a competitor", "I'm a writer", "I'm a musician", "I'm a design editor", "I'm a dreamer"];
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
const $ = s => document.querySelector(s);
const esc = s => String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
if (EMAIL) {
  document.querySelectorAll('.em').forEach(e => { e.textContent = EMAIL; e.hidden = false; });
  document.querySelectorAll('.emLink').forEach(e => e.href = 'mailto:' + EMAIL);
  document.querySelectorAll('.emLink').forEach(e => e.hidden = false);
}
const nameEl = $('#name'), NAME = nameEl.textContent; nameEl.setAttribute('aria-label', NAME);
nameEl.innerHTML = NAME.split(' ').map((w, i) => `<span aria-hidden="true" style="transition-delay:${(.1 + i * .14).toFixed(2)}s">${esc(w)}</span>`).join(' ');
const hero = $('#top');
requestAnimationFrame(() => document.body.classList.add('ready'));
let toastT;
function toast(msg) { const el = $('#toast'); el.textContent = msg; el.classList.add('on'); clearTimeout(toastT); toastT = setTimeout(() => el.classList.remove('on'), 2400); }
let di = 0; const dreamEl = $('#dream');
setInterval(() => {
  if (document.hidden) return; di = (di + 1) % DREAMS.length;
  if (reduce) { dreamEl.textContent = DREAMS[di]; return; }
  dreamEl.classList.add('swap'); setTimeout(() => { dreamEl.textContent = DREAMS[di]; dreamEl.classList.remove('swap'); }, 300);
}, 2200);

/* ---------- shared bits ---------- */
const modal = $('#modal'), mBody = $('#mBody'), lb = $('#lightbox');
let modalOpen = false, lastFocus = null;
function openModal(html) { lastFocus = document.activeElement; mBody.innerHTML = html; modal.hidden = false; modalOpen = true; $('#mClose').focus(); initAlbum(); initShelf(); initArt(); }
function closeModal() { if (audio) { audio.pause(); audio = null; playing = null; } modal.hidden = true; modalOpen = false; if (lastFocus) lastFocus.focus(); }
$('#mClose').addEventListener('click', closeModal);
modal.addEventListener('click', e => { if (e.target === modal) closeModal(); });
lb.addEventListener('click', e => { if (e.target === lb || e.target.closest('[data-lbclose]')) lb.hidden = true; });
addEventListener('keydown', e => { if (e.key === 'Escape') { if (!lb.hidden) lb.hidden = true; else if (modalOpen) closeModal(); } });
const pol = (src, cap) => `<div class="pol">${src ? `<img src="${src}" alt="${esc(cap)}">` : `<div class="ph">photo coming soon</div>`}<span>${esc(cap)}</span></div>`;

/* ---------- the village shops ---------- */
const BOOKS = [['Before the Coffee Gets Cold', 'Toshikazu Kawaguchi', '#cfe6ea'], ['Twice', 'Mitch Albom', '#c9d9ec'], ['Time Wise', 'Amantha Imber', '#e4e4e4'], ['Artemis Fowl', 'Eoin Colfer', '#d6d0e4'], ['The Next Conversation', 'Jefferson Fisher', '#ebebe6'], ['Sweet Bean Paste', 'Durian Sukegawa', '#f0dde2'], ['Atomic Habits', 'James Clear', '#efe9e0'], ['The Twelve Kingdoms', 'Fuyumi Ono', '#f1ddd2'], ['Candide', 'Voltaire', '#e3eac8'], ['The Healing Hippo of Hinode Park', 'Michiko Aoyama', '#e8e0ec'], ['The Let Them Theory', 'Mel Robbins', '#d4ead0'], ['The Art of War', 'Sun Tzu', '#f3d3d8']];
const TRACKS = [['CROWN', 'TOMORROW X TOGETHER'], ['Mamma Mia', 'ABBA'], ['The Seventh Season (Ostinato)', 'New Trolls'], ['Where No One Goes', 'Jónsi, John Powell'], ['odoriko', 'Vaundy'], ['アイネクライネ', 'Kenshi Yonezu'], ['逆夢', 'King Gnu'], ['Ao No Waltz', 'Eve'], ['たぶん', 'YOASOBI'], ['jellyous', 'ILLIT'], ['Hype Boy', 'NewJeans'], ['Reprise', 'Joe Hisaishi'], ['Break My Stride', 'Matthew Wilder'], ['Uptown Girl', 'Westlife'], ['Lose Yourself', 'Eminem'], ['Killer Queen', 'Queen'], ['…Baby One More Time', 'Britney Spears'], ['Cloud 9', 'Beach Bunny'], ['Thriller', 'Michael Jackson'], ['What is Love?', 'TWICE'], ['Liebestraum No. 3', 'Franz Liszt · Lang Lang'], ['Arabesque No. 1', 'Claude Debussy']];
const FILMS = [['How to Train Your Dragon', 2010, 'all-time favourite', '#9ab7d6'], ['Inception', 2010, 'on my list', '#c9cfd8'], ['12 Angry Men', 1957, 'on my list', '#d8d2c6'], ['Avengers: Doomsday', 2026, 'on my list', '#d6c7d8']];
/* real artwork, looked up in the visitor's browser and remembered */
const ART_KEY = 'ek-art-v1';
let artCache = {}; try { artCache = JSON.parse(localStorage.getItem(ART_KEY) || '{}'); } catch (e) {}
const saveArt = () => { try { localStorage.setItem(ART_KEY, JSON.stringify(artCache)); } catch (e) {} };
let jpN = 0;
function jsonp(url) {
  return new Promise((res, rej) => {
    const cb = '__ek' + (++jpN), sc = document.createElement('script'), done = () => { delete window[cb]; sc.remove(); };
    const to = setTimeout(() => { done(); rej(new Error('timeout')); }, 9000);
    window[cb] = d => { clearTimeout(to); done(); res(d); };
    sc.onerror = () => { clearTimeout(to); done(); rej(new Error('net')); };
    sc.src = url + (url.includes('?') ? '&' : '?') + 'callback=' + cb; document.head.appendChild(sc);
  });
}
const normT = x => String(x).toLowerCase().normalize('NFKC').replace(/[^\p{L}\p{N}]+/gu, ' ').trim();
async function itunes(key, term, entity, pick) {
  if (key in artCache) return artCache[key];
  try {
    const d = await jsonp(`https://itunes.apple.com/search?term=${encodeURIComponent(term)}&entity=${entity}&limit=10&country=CA`);
    const r = (d.results || []).find(pick) || null;
    artCache[key] = r ? { img: (r.artworkUrl100 || '').replace('100x100bb', '400x400bb'), url: r.trackViewUrl || r.collectionViewUrl || '', prev: r.previewUrl || '' } : null;
    saveArt(); return artCache[key];
  } catch (e) { return null; }
}
async function openlib(key, title, author) {
  if (key in artCache) return artCache[key];
  try {
    const d = await (await fetch(`https://openlibrary.org/search.json?title=${encodeURIComponent(title)}&author=${encodeURIComponent(author)}&limit=5&fields=key,cover_i`)).json();
    const r = (d.docs || []).find(x => x.cover_i);
    artCache[key] = r ? { img: `https://covers.openlibrary.org/b/id/${r.cover_i}-M.jpg`, url: 'https://openlibrary.org' + r.key } : null;
    saveArt(); return artCache[key];
  } catch (e) { return null; }
}
async function pool(items, n, fn) { let i = 0; await Promise.all(Array.from({ length: n }, async () => { while (i < items.length) { const k = i++; await fn(items[k], k); } })); }
function putImg(box, src) { if (!box || !src || box.querySelector('img')) return; const im = new Image(); im.alt = ''; im.onload = () => box.appendChild(im); im.src = src; }
let audio = null, playing = null;
function initArt() {
  mBody.querySelectorAll('[data-book]').forEach(el => { const b = BOOKS[+el.dataset.book]; openlib('b:' + b[0], b[0], b[1]).then(r => { if (r) { putImg(el.querySelector('.img'), r.img); el.href = r.url; } }); });
  mBody.querySelectorAll('[data-film]').forEach(el => { const f = FILMS[+el.dataset.film];
    itunes('f:' + f[0], f[0], 'movie', r => normT(r.trackName).startsWith(normT(f[0])) && String(r.releaseDate || '').startsWith(String(f[1]))).then(r => { if (r) { putImg(el.querySelector('.img'), r.img); if (r.url) el.href = r.url; } }); });
  const songs = [...mBody.querySelectorAll('[data-song]')];
  if (songs.length) pool(songs, 3, async el => { const k = +el.dataset.song, t = TRACKS[k], art = normT(t[1].split(/[·,]/)[0]);
    const r = await itunes('s:' + t[0] + '|' + t[1], t[0] + ' ' + t[1].split('·')[0], 'song', x => normT(x.artistName).includes(art) || art.includes(normT(x.artistName)));
    if (!r) return; putImg(el, r.img); el.dataset.prev = r.prev || ''; const a = mBody.querySelector(`[data-songlink="${k}"]`); if (a && r.url) a.href = r.url; });
  mBody.querySelectorAll('[data-song]').forEach(el => el.addEventListener('click', () => {
    const src = el.dataset.prev; if (!src) { const a = mBody.querySelector(`[data-songlink="${el.dataset.song}"]`); if (a) window.open(a.href, '_blank', 'noopener'); return; }
    if (playing === el) { audio.pause(); el.classList.remove('play'); playing = null; return; }
    if (audio) audio.pause(); if (playing) playing.classList.remove('play');
    audio = new Audio(src); audio.volume = .7; audio.play().catch(() => {}); playing = el; el.classList.add('play');
    audio.onended = () => { el.classList.remove('play'); playing = null; };
  }));
}
const DISC = ['#9cc2e8', '#f2c14e', '#d9534f', '#6aa0c8', '#e8a0a8', '#c0392b', '#5b8a8c', '#cfcfcf', '#b9a8e0', '#2c3e50', '#3a4fa0', '#a83246', '#d8b46a', '#3b6bb5', '#2a2a2a', '#7a1f1f', '#f3b6c4', '#f6e58d', '#d4a017', '#e8c5a0', '#e06c3a', '#7bc96f'];
const SHOPS = [
  { name: 'Bookstore', body: () => `<p class="kicker">The bookstore</p><h2>My bookshelf</h2><p class="lead">I'm diving back into reading 15+ books a year, particularly Japanese fiction. Tap a cover to look it up.</p><div class="covers">${BOOKS.map((b, i) => `<a class="cov" data-book="${i}" href="https://openlibrary.org/search?q=${encodeURIComponent(b[0] + ' ' + b[1])}" target="_blank" rel="noopener"><div class="img" style="--c:${b[2]}">${esc(b[0])}</div><b>${esc(b[0])}</b><span>${esc(b[1])}</span></a>`).join('')}</div><p class="credit">Covers from Open Library.</p><div class="album short">${pol('taiwan-library.jpg', 'a library break in Taiwan')}</div>` },
  { name: 'Café', body: () => `<p class="kicker">The café</p><h2>My usual</h2><p class="lead">A fruity green tea and a big bowl of noodles, every time.</p><ul class="menu"><h4>Drinks</h4><li><b>Peach green tea</b><span>always</span></li><li><b>Passion fruit green tea</b><span>also always</span></li><h4>Curry udon in Toronto</h4><li><b>Udon Kitanoya</b><span>Osaka-style · Bloor St W</span></li><li><b>Manpuku</b><span>curry udon with beef · downtown</span></li><li><b>Zen Sanuki Udon</b><span>beef curry udon</span></li><li><b>Mikaku Udon Bar</b><span>chicken curry udon · Carlton St</span></li></ul><div class="album short">${pol('venice.jpg', 'hot chocolate in Venice')}</div>` },
  { name: 'Music Hall', body: () => `<p class="kicker">The music hall &amp; practice room</p><h2>What's playing</h2><p class="lead">I play piano and oboe, and I'm learning the guitar. I listen to K-pop, J-pop, 1990s–2000s, film soundtracks, classical, and Eminem, across about 50 Spotify playlists for every mood.</p><ul class="tags"><li>Oboe · concert band &amp; WooWoo Ensemble, 2022–2026</li><li>Piano</li><li>Learning guitar</li></ul><ul class="tracks">${TRACKS.map((t, i) => `<li><button class="art" type="button" data-song="${i}" style="--c:${DISC[i % DISC.length]}" aria-label="Play a preview of ${esc(t[0])}"></button><div><a data-songlink="${i}" href="https://music.apple.com/search?term=${encodeURIComponent(t[0] + ' ' + t[1])}" target="_blank" rel="noopener"><b>${esc(t[0])}</b><span>${esc(t[1])}</span></a></div></li>`).join('')}</ul><p class="credit">Artwork and 30-second previews from Apple Music.</p>` },
  { name: 'Cinema', body: () => `<p class="kicker">The cinema</p><h2>Now showing</h2><p class="lead">Movies are how I study storytelling: pacing, framing, colour, and how a scene makes you feel before you know why.</p><div class="ticket"><div class="main"><small>All-time favourite</small><b>How to Train Your Dragon</b><small>Favourite dragon: Toothless</small></div><div class="stub">ADMIT ONE</div></div><h4 class="kicker" style="margin-top:26px">The lineup</h4><div class="covers">${FILMS.map((f, i) => `<a class="cov film" data-film="${i}" href="https://tv.apple.com/search?term=${encodeURIComponent(f[0])}" target="_blank" rel="noopener"><div class="img" style="--c:${f[3]}">${esc(f[0])}</div><b>${esc(f[0])}</b><span>${esc(f[2])}</span></a>`).join('')}</div><p class="credit">Posters from Apple TV.</p>` },
  { name: 'Dojo', body: () => `<p class="kicker">The dojo</p><h2>Things I practise</h2><p class="lead">Everything here takes reps. Kendo with the University of Toronto Kendo Club, British Parliamentary debate, and public speaking: I've spoken at TEDx, gave my valedictory address, and I'm aiming to MC or speak at 3+ events in 2026.</p><ul class="menu"><h4>On the practice schedule</h4><li><b>Kendo</b><span>U of T Kendo Club · 2026–now</span></li><li><b>Public speaking</b><span>TEDx 2025 · valedictorian 2026 · 3+ events in 2026</span></li><li><b>Debate</b><span>British Parliamentary</span></li><li><b>Teaching</b><span>English &amp; Music at Shinkaie Elementary, Taiwan</span></li></ul><div class="album short">${pol('teaching.jpg', 'Teacher Ellis!')}${pol('deca-medal.jpg', 'all that practice paid off')}</div>` }
];
function openShop(i) { openModal(SHOPS[i].body()); }
function initShelf() {
  const sh = $('#shelf'); if (!sh) return;
  sh.querySelector('.spine').classList.add('on');
  sh.addEventListener('click', e => { const b = e.target.closest('.spine'); if (!b) return; sh.querySelectorAll('.spine').forEach(x => x.classList.toggle('on', x === b)); const k = BOOKS[+b.dataset.i]; $('#bookinfo').innerHTML = `<b>${esc(k[0])}</b> · ${esc(k[1])}`; });
}
function initAlbum() {
  const al = mBody.querySelector('.album'); if (!al) return;
  setTimeout(() => {
    const ps = [...al.querySelectorAll('.pol')], W = al.clientWidth, Hh = al.clientHeight;
    let zTop = 10;
    ps.forEach((p, i) => {
      const pw = p.offsetWidth, ph = p.offsetHeight;
      p.style.left = Math.max(6, Math.min(W - pw - 6, 14 + i * (W - pw - 28) / Math.max(1, ps.length - 1))) + 'px';
      p.style.top = Math.max(6, Math.min(Hh - ph - 6, 18 + (i % 2) * 40)) + 'px';
      p.style.transform = `rotate(${(i % 2 ? 1 : -1) * (2 + i * 2)}deg)`;
      let sx, sy, ox, oy;
      p.addEventListener('pointerdown', e => { e.preventDefault(); p.setPointerCapture(e.pointerId); sx = e.clientX; sy = e.clientY; ox = p.offsetLeft; oy = p.offsetTop; p.classList.add('drag'); p.style.zIndex = ++zTop; });
      p.addEventListener('pointermove', e => { if (!p.classList.contains('drag')) return; p.style.left = Math.max(-40, Math.min(W - pw + 40, ox + e.clientX - sx)) + 'px'; p.style.top = Math.max(-40, Math.min(Hh - ph + 40, oy + e.clientY - sy)) + 'px'; });
      const up = () => p.classList.remove('drag');
      p.addEventListener('pointerup', up); p.addEventListener('pointercancel', up);
    });
  }, 30);
}

/* ---------- the museum ---------- */
const S = (inner) => `<svg viewBox="0 0 100 100" aria-hidden="true">${inner}</svg>`;
const A = {
  video: S('<rect x="14" y="30" width="52" height="40" rx="8" fill="#15131d"/><path d="M66 44l20-12v36L66 56z" fill="#3e6b52"/><circle cx="30" cy="22" r="8" fill="none" stroke="#15131d" stroke-width="4"/><circle cx="50" cy="22" r="8" fill="none" stroke="#15131d" stroke-width="4"/><circle cx="76" cy="20" r="5" fill="#e0566b"/>'),
  clock: S('<rect x="18" y="16" width="64" height="70" rx="10" fill="#1b2a5a"/><rect x="24" y="24" width="52" height="54" rx="4" fill="#2d4fa8"/><path d="M24 40h52M24 54h52M24 68h52" stroke="#7fb4ff" stroke-width="1" opacity=".5"/><path d="M38 24v54" stroke="#9fe8ff" stroke-width="1.5"/><circle cx="38" cy="36" r="3" fill="#9fe8ff"/>'),
  bonsai: S('<path d="M28 78h44l-5 14H33z" fill="#2d4a6e"/><path d="M50 78C48 66 54 58 48 46" stroke="#5a3b26" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M49 60C40 56 34 56 28 52M50 52C58 48 64 46 72 42" stroke="#5a3b26" stroke-width="3" fill="none" stroke-linecap="round"/><g fill="#3e6b52"><ellipse cx="28" cy="48" rx="14" ry="8"/><ellipse cx="72" cy="38" rx="15" ry="9"/><ellipse cx="48" cy="34" rx="17" ry="10"/></g><g fill="#7fae7f"><ellipse cx="25" cy="45" rx="7" ry="3"/><ellipse cx="69" cy="35" rx="8" ry="3"/><ellipse cx="44" cy="30" rx="9" ry="4"/></g>'),
  letter: S('<rect x="14" y="26" width="72" height="50" rx="4" fill="#3b2a2f"/><path d="M14 30l36 26 36-26" fill="none" stroke="#f3c6d0" stroke-width="3"/><text x="50" y="70" text-anchor="middle" font-family="Georgia" font-style="italic" font-size="12" fill="#f3c6d0">Take Two</text>'),
  laptop: S('<rect x="18" y="24" width="64" height="42" rx="4" fill="#15131d"/><rect x="22" y="28" width="56" height="34" fill="#eef2ff"/><rect x="26" y="32" width="20" height="26" rx="2" fill="#c6d6ff"/><rect x="50" y="32" width="24" height="11" rx="2" fill="#ffd6e2"/><rect x="50" y="46" width="24" height="12" rx="2" fill="#cdeee4"/><path d="M10 70h80l-6 6H16z" fill="#a7a5b2"/>'),
  paper: S('<g transform="rotate(-6 50 50)"><rect x="18" y="16" width="64" height="72" fill="#f7f3ea" stroke="#ddd6c8"/><rect x="24" y="22" width="52" height="9" fill="#15131d"/><rect x="24" y="36" width="28" height="22" fill="#cbbfa6"/><g fill="#a49d90"><rect x="56" y="36" width="20" height="3"/><rect x="56" y="42" width="20" height="3"/><rect x="56" y="48" width="16" height="3"/><rect x="24" y="64" width="52" height="3"/><rect x="24" y="70" width="52" height="3"/><rect x="24" y="76" width="40" height="3"/></g></g>'),
  brief: S('<rect x="16" y="36" width="68" height="46" rx="6" fill="#5a3b26"/><rect x="38" y="26" width="24" height="12" rx="4" fill="none" stroke="#5a3b26" stroke-width="5"/><rect x="16" y="52" width="68" height="4" fill="#3e2818"/><rect x="45" y="50" width="10" height="9" rx="2" fill="#d9b97a"/>'),
  cup: S('<path d="M32 16h36v20c0 14-8 22-18 22S32 50 32 36z" fill="#d9b25a"/><path d="M32 22H20c0 10 5 16 13 16M68 22h12c0 10-5 16-13 16" stroke="#d9b25a" stroke-width="5" fill="none"/><rect x="44" y="56" width="12" height="14" fill="#b8913e"/><rect x="30" y="70" width="40" height="10" rx="2" fill="#15131d"/>'),
  cap: S('<path d="M50 22L90 40 50 58 10 40z" fill="#15131d"/><path d="M28 48v16c0 6 10 12 22 12s22-6 22-12V48L50 58z" fill="#2a2838"/><path d="M80 44v22" stroke="#d9b25a" stroke-width="3"/><circle cx="80" cy="68" r="4" fill="#d9b25a"/>'),
  medal: S('<path d="M36 10l14 30 14-30z" fill="#3e6b52"/><circle cx="50" cy="60" r="24" fill="#d9b25a"/><circle cx="50" cy="60" r="17" fill="none" stroke="#b8913e" stroke-width="3"/><path d="M50 49l4 8 9 1-7 6 2 9-8-5-8 5 2-9-7-6 9-1z" fill="#fff4cf"/>'),
  star: S('<rect x="22" y="16" width="56" height="68" rx="4" fill="#2a2838"/><rect x="28" y="22" width="44" height="56" rx="2" fill="#f6f1e6"/><path d="M50 32l6 12 13 2-9 9 2 13-12-6-12 6 2-13-9-9 13-2z" fill="#d9b25a"/>'),
  medal5: S('<path d="M36 10l14 30 14-30z" fill="#2d4a6e"/><circle cx="50" cy="60" r="24" fill="#c6cad2"/><text x="50" y="67" text-anchor="middle" font-size="20" font-family="Georgia" fill="#5a5f6a">5</text>'),
  trophy: S('<path d="M32 16h36v20c0 14-8 22-18 22S32 50 32 36z" fill="#d6dae2"/><path d="M32 22H20c0 10 5 16 13 16M68 22h12c0 10-5 16-13 16" stroke="#d6dae2" stroke-width="5" fill="none"/><rect x="44" y="56" width="12" height="14" fill="#aab0bc"/><rect x="30" y="70" width="40" height="10" rx="2" fill="#2d4a6e"/>'),
  mic: S('<rect x="38" y="12" width="24" height="40" rx="12" fill="#15131d"/><path d="M28 42c0 14 10 22 22 22s22-8 22-22" stroke="#a7a5b2" stroke-width="4" fill="none"/><rect x="47" y="64" width="6" height="16" fill="#a7a5b2"/><rect x="34" y="80" width="32" height="6" rx="3" fill="#a7a5b2"/><circle cx="76" cy="20" r="7" fill="#e0566b"/>'),
  rocket: S('<path d="M50 10c14 12 18 30 12 52H38C32 40 36 22 50 10z" fill="#eef1f6" stroke="#15131d" stroke-width="3"/><circle cx="50" cy="36" r="7" fill="#6f9bd1" stroke="#15131d" stroke-width="3"/><path d="M38 50l-12 16 14-2M62 50l12 16-14-2" fill="#3e6b52"/><path d="M43 64l7 20 7-20z" fill="#f2a541"/>'),
  scale: S('<path d="M50 16v62M30 84h40" stroke="#15131d" stroke-width="4"/><path d="M22 30h56" stroke="#15131d" stroke-width="3"/><path d="M22 30l-10 24h20zM78 30l-10 24h20z" fill="#d9b25a" stroke="#15131d" stroke-width="2"/><circle cx="50" cy="16" r="5" fill="#15131d"/>'),
  leaf: S('<path d="M20 80C20 40 50 18 84 16c0 40-24 66-64 64z" fill="#6fa36c"/><path d="M20 80L70 30" stroke="#2f5a38" stroke-width="3"/>'),
  book: S('<path d="M14 24h30c4 0 6 3 6 6v54c0-4-3-6-6-6H14z" fill="#f3e7cf" stroke="#15131d" stroke-width="2.5"/><path d="M86 24H56c-4 0-6 3-6 6v54c0-4 3-6 6-6h30z" fill="#fff" stroke="#15131d" stroke-width="2.5"/><path d="M22 38h20M22 48h20M58 38h20M58 48h20" stroke="#a49d90" stroke-width="2"/>'),
  podium: S('<path d="M30 44h40l-6 44H36z" fill="#7b4f35"/><rect x="24" y="38" width="52" height="8" rx="2" fill="#5a3b26"/><path d="M50 38V24" stroke="#15131d" stroke-width="3"/><rect x="44" y="12" width="12" height="14" rx="6" fill="#15131d"/>')
};
const MADE = [
  { a: 'bonsai', cat: 'Website', t: 'Bonsai', s: 'growth that you can cultivate', d: 'After interviewing 30+ ambitious, entrepreneurial-minded university students, I built Bonsai: a gamified personal growth platform for ambitious students. 100+ early-access sign-ups so far, and it got me into the Cansbridge Scholars and Buildspace programs.', url: 'https://mybonsai.vercel.app', link: 'Visit Bonsai' },
  { a: 'clock', cat: 'Website', t: 'Minutely', s: 'a planner for tracking what you do, every minute', d: 'One of the first activities I did as an Innovate at TKS was the time-tracking challenge: tracking exactly what I did, every minute. Minutely turns that into a planner.' },
  { a: 'letter', cat: 'Newsletter', t: 'Take Two', s: 'two takeaways, every month', d: 'I write two takeaways from every month. My goal is to publish on the 2nd day of every month, for the whole year. Keep me accountable!' },
  { a: 'video', cat: 'Video', t: '@lockinwithellis', s: 'my journey to becoming a personal growth influencer', d: 'This summer I started a video series sharing the lessons I had learnt about personal growth with people around the globe.' }
];
const WORKED = [
  { a: 'laptop', cat: 'Oct 2026 – now', t: 'Product Designer, TKS', s: 'The Knowledge Society', d: 'Leading UX/UI design and front-end product development for TKS Life, a platform used by 6,500+ students in the TKS program around the world. User flows, wireframes and interactive prototypes, shaped by 40+ stakeholder interviews.', url: 'https://tks.world', link: 'Visit TKS' },
  { a: 'paper', cat: 'Aug 2026 – now', t: 'Design Editor, The Strand', s: 'The 2nd-largest student newspaper at U of T', d: 'Designing and laying out each issue in Adobe InDesign, working with section editors to turn finished articles into pages.' },
  { a: 'brief', cat: '2026 – now', t: 'Consulting & research', s: 'Rotman Commerce', d: 'Pro-bono consultant for BMW Financial Services with the Rotman Commerce Innovation Group, and researcher on a strategic engagement for Kumon with the Rotman Commerce Consulting Association.' },
  { a: 'rocket', cat: 'May – Jul 2026', t: 'Builder, Zerobase', s: 'Season 4', d: 'A builder in Zerobase Season 4, shipping my own projects alongside other young builders.' },
  { a: 'scale', cat: 'Feb – Jun 2025', t: 'Legal Assistant', s: 'Kane Law Professional Corporation', d: 'Supported a law practice with documents, client files and day-to-day operations.' },
  { a: 'leaf', cat: 'Jul – Aug 2023', t: 'Assistant Program Director', s: 'Halton Environmental Network', d: 'Helped run environmental programs for young people in Halton.' },
  { a: 'book', cat: 'Aug – Nov 2022', t: 'Tutor', s: 'Academy for Mathematics & English', d: 'Tutored students in math and English in Oakville.' }
];
const LED = [
  { a: 'podium', img: 'icdc.jpg', cat: 'Leadership', t: 'DECA Chapter President', s: 'Iroquois Ridge DECA', d: 'Led my school\'s DECA chapter, and brought it back to the International Career Development Conference: my second ICDC, this time as president.' },
  { a: 'bonsai', img: 'tree-sale.jpg', cat: 'Leadership', t: 'President, Oakville Junior Optimist Club', s: 'Community service', d: 'Led the Oakville Junior Optimist Club, including helping out at the annual Christmas tree sale (tree hugging included).' },
  { a: 'mic', img: 'teaching.jpg', cat: 'Overseas teaching camp', t: 'Teacher Ellis', s: 'Shinkaie Elementary School, Taiwan', d: 'Taught English and Music to elementary students in Taiwan as part of an overseas teaching camp.' }
];
const HONOURS = [
  { a: 'star', cat: '2026', t: 'Cansbridge Scholar', s: 'Artemis Cohort · Diana Liu Memorial Scholarship', d: 'Selected as a Cansbridge Scholar in the Artemis Cohort, and awarded the Diana Liu Memorial Scholarship.' },
  { a: 'cup', cat: '2026', t: '1st Place', s: 'CPA Way Case Competition', d: 'First place at the CPA Way Case Competition.' },
  { a: 'cap', cat: '2026', t: 'Valedictorian', s: 'Iroquois Ridge High School', d: 'Valedictorian of the class of 2026, and gave the valedictory address.' },
  { a: 'medal', cat: '2026', t: 'Chung Scholarship', s: 'Rotman Commerce · U of T Book Award', d: 'Rotman Commerce Chung Scholarship, plus the University of Toronto Book Award.' },
  { a: 'star', cat: '2025', t: 'Top 100 Emerging Innovators', s: 'Horn Entrepreneurship, University of Delaware', d: 'Named one of the Top 100 Emerging Innovators by Horn Entrepreneurship at the University of Delaware.' },
  { a: 'medal5', img: 'deca-medal.jpg', cat: '2025', t: 'Top 5 Internationally', s: 'DECA ICDC · Entrepreneurship Independent Business Plan', d: 'Placed in the top 5 internationally at DECA\'s International Career Development Conference in the Entrepreneurship Independent Business Plan (EIB) event. Yes, I bit the medal.' },
  { a: 'trophy', cat: '2025', t: '1st Place', s: 'Tech Under Twenty Cup', d: 'First place at the Tech Under Twenty Cup.' },
  { a: 'mic', cat: '2025', t: 'TEDx Speaker', s: 'TEDx Iroquois Ridge High School', d: 'Spoke at TEDx Iroquois Ridge High School.' },
  { a: 'letter', cat: 'Certification', t: 'DELF B2', s: 'French, full professional', d: 'Certified French at the DELF B2 level.' }
];
const GROUPS = { A: MADE, B: WORKED, L: LED, C: HONOURS };
const caseHTML = (c, i, w) => `<button class="case" type="button" data-w="${w}" data-i="${i}"><div class="vit">${c.img ? `<img class="vph" src="${c.img}" alt="" loading="lazy">` : A[c.a]}</div><div class="label"><small>${esc(c.cat)}</small><b>${esc(c.t)}</b><span>${esc(c.s)}</span></div></button>`;
Object.entries(GROUPS).forEach(([w, list]) => { $('#cases' + w).innerHTML = list.map((c, i) => caseHTML(c, i, w)).join(''); });
function openCase(c) {
  openModal(`<div class="mlabel">${c.img ? `<img class="mphoto" src="${c.img}" alt="${esc(c.t)}">` : `<div class="art">${A[c.a]}</div>`}<p class="kicker">${esc(c.cat)}</p><h2>${esc(c.t)}</h2><p class="lead" style="font-weight:400">${esc(c.s)}</p><p class="lead">${esc(c.d)}</p>${c.url ? `<a class="btn" href="${c.url}">${esc(c.link)} <span>↗</span></a>` : ''}</div>`);
}
document.querySelectorAll('.cases').forEach(el => el.addEventListener('click', e => {
  const b = e.target.closest('.case'); if (!b) return; openCase(GROUPS[b.dataset.w][+b.dataset.i]);
}));

/* ---------- the gallery ---------- */
const GOALS = [
  { t: 'The Reader', y: '2026', g: 'Read 15+ books this year, especially Japanese fiction', art: 'read' },
  { t: 'The Speaker', y: '2026', g: 'MC or speak at 3+ events', art: 'stage' },
  { t: 'The Musician', y: '2026', g: 'Learn the guitar, alongside piano and oboe', art: 'song' },
  { t: 'The Writer', y: '2026', g: 'Publish Take Two on the 2nd of every month, all year', art: 'write' }
];
const ART = {
  read: '<rect width="200" height="250" fill="#f1d2b0"/><rect y="160" width="200" height="90" fill="#c98868"/><circle cx="150" cy="70" r="28" fill="#fbe7c0"/><rect x="28" y="40" width="80" height="100" rx="3" fill="#7d9cc8"/><rect x="32" y="44" width="72" height="92" fill="#b6d0ef"/><path d="M68 44v92M32 90h72" stroke="#7d9cc8" stroke-width="3"/><g transform="translate(46 168)"><rect width="110" height="15" rx="2" fill="#7b5a44"/><rect x="8" y="-15" width="96" height="15" rx="2" fill="#d38aa0"/><rect x="2" y="-30" width="100" height="15" rx="2" fill="#4f7a96"/><rect x="14" y="-44" width="80" height="14" rx="2" fill="#e5bd62"/></g>',
  stage: '<rect width="200" height="250" fill="#262040"/><path d="M100 0L40 205h120z" fill="#ffeac0" opacity=".32"/><rect y="205" width="200" height="45" fill="#6b2d3c"/><ellipse cx="100" cy="205" rx="60" ry="9" fill="#ffeac0" opacity=".45"/><rect x="95" y="145" width="10" height="60" rx="4" fill="#191428"/><circle cx="100" cy="133" r="13" fill="#191428"/><g fill="#3d3156"><circle cx="20" cy="238" r="11"/><circle cx="50" cy="238" r="11"/><circle cx="80" cy="238" r="11"/><circle cx="120" cy="238" r="11"/><circle cx="150" cy="238" r="11"/><circle cx="180" cy="238" r="11"/></g>',
  song: '<rect width="200" height="250" fill="#34407a"/><circle cx="58" cy="62" r="38" fill="#f4d4e0" opacity=".55"/><path d="M0 175C40 145 70 205 110 175S170 145 200 170V250H0z" fill="#5d72c2"/><path d="M0 200C50 175 80 225 130 200S180 185 200 195V250H0z" fill="#93a9ea"/><g transform="translate(70 70) rotate(-20)"><ellipse cx="30" cy="80" rx="30" ry="34" fill="#c98a4b"/><circle cx="30" cy="74" r="10" fill="#3a2414"/><rect x="25" y="-10" width="10" height="60" fill="#5a3b26"/><rect x="22" y="-22" width="16" height="16" rx="3" fill="#3a2414"/></g>',
  write: '<rect width="200" height="250" fill="#efe6d8"/><rect x="30" y="40" width="140" height="170" rx="3" fill="#fffdf8" stroke="#d9cfbf"/><g fill="#c8bca8"><rect x="46" y="70" width="108" height="5" rx="2"/><rect x="46" y="86" width="96" height="5" rx="2"/><rect x="46" y="102" width="104" height="5" rx="2"/><rect x="46" y="134" width="90" height="5" rx="2"/><rect x="46" y="150" width="100" height="5" rx="2"/></g><text x="46" y="60" font-family="Georgia" font-style="italic" font-size="16" fill="#8a4a5a">Take Two</text><path d="M150 170l22-60 8 3-22 60z" fill="#d9a441"/><path d="M150 170l-2 12 9-8z" fill="#3a2a1a"/>'
};
const paint = k => `<svg viewBox="0 0 200 250" preserveAspectRatio="xMidYMid slice"><g filter="url(#pencil)">${ART[k]}</g><g class="col">${ART[k]}</g></svg>`;
$('#wall').innerHTML = GOALS.map((g, i) => `<button class="piece" type="button" data-i="${i}"><div class="frame"><div class="canvas">${paint(g.art)}</div></div><div class="plaque"><small>Self-portrait · ${esc(g.y)}</small><b>${esc(g.t)}</b><i>${esc(g.g)}</i></div></button>`).join('');
function openGoal(i) {
  const g = GOALS[i];
  lb.innerHTML = `<div class="inner"><div class="frame"><div class="canvas">${paint(g.art)}</div></div><div><p class="kicker">Self-portrait · ${esc(g.y)}</p><h3>${esc(g.t)}</h3><p style="font-size:18px;font-weight:300">${esc(g.g)}</p><button class="btn ghost" type="button" data-lbclose style="margin-top:22px">Back to the gallery</button></div></div>`;
  lb.hidden = false; lb.querySelector('[data-lbclose]').focus();
}
$('#wall').addEventListener('click', e => { const b = e.target.closest('.piece'); if (b) openGoal(+b.dataset.i); });

/* ---------- what stands in the 3D halls ---------- */
const SHAPE = { cup: 0, trophy: 0.1, medal: 1, medal5: 1.1, laptop: 2, paper: 3, brief: 3, bonsai: 4, leaf: 4, mic: 5, podium: 5, cap: 6, rocket: 7, scale: 8, book: 9, letter: 10, video: 11, clock: 12, star: 13 };
const PHOTOS = ['deca-medal.jpg', 'icdc.jpg', 'tree-sale.jpg', 'teaching.jpg', 'taiwan-library.jpg', 'venice.jpg'];
const MUSEUM = [];
[[MADE, 0], [WORKED, 1], [LED, 2], [HONOURS, 3]].forEach(([list, g]) => list.forEach(c => MUSEUM.push({ c, g, shape: c.img ? 14 : SHAPE[c.a] ?? 13, cell: c.img ? PHOTOS.indexOf(c.img) : -1 })));
const GARDEN = GOALS.map((g, i) => ({ i, slot: [21, 23, 1, 3][i], cell: 8 + i }));

/* ---------- village signs ---------- */
const signsEl = $('#signs'), bubbleEl = $('#bubble');
SHOPS.forEach((s, i) => {
  s.anchor = [(i - 2) * 2.62, 2.2, -7.2];
  s.el = document.createElement('button'); s.el.type = 'button'; s.el.className = 'sign'; s.el.textContent = s.name; s.el.setAttribute('aria-label', 'Enter the ' + s.name);
  s.el.addEventListener('click', () => openShop(i));
  signsEl.appendChild(s.el);
});

