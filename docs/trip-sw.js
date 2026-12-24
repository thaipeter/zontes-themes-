// สมุดทริปใช้ได้ตอนไม่มีเน็ต: ดูแลเฉพาะไฟล์ของหน้านี้ ไม่ยุ่งกับหน้าธีมหรือระบบอื่น
const C='zt-trip-shell-1',B=new URL('./',self.location).pathname,F=['trip.html','trip.webmanifest','lib/leaflet.js','lib/leaflet.css','icons/trip-180.png','icons/trip-192.png',
'anuphan-thai-400','anuphan-thai-500','anuphan-thai-600','anuphan-latin-400','anuphan-latin-500','anuphan-latin-600','saira-condensed-latin-500','saira-condensed-latin-600'].map(f=>B+(f.includes('.')?f:'fonts/'+f+'-normal.woff2'));
self.addEventListener('install',e=>e.waitUntil(caches.open(C).then(c=>c.addAll(F)).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(x=>x.startsWith('zt-trip-shell-')&&x!==C).map(x=>caches.delete(x)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',e=>{const u=new URL(e.request.url);if(e.request.method!=='GET'||u.origin!==location.origin||!F.includes(u.pathname))return;
  const hit=()=>caches.match(u.pathname);
  if(u.pathname!==B+'trip.html')return e.respondWith(hit().then(r=>r||fetch(e.request)));
  // หน้าเว็บ: เอาของใหม่ก่อน ถ้าเน็ตช้าเกิน 4 วิ หรือไม่มีเน็ต ใช้ที่เก็บไว้
  const net=fetch(e.request).then(r=>{if(r.ok){const k=r.clone();e.waitUntil(caches.open(C).then(c=>c.put(u.pathname,k)))}return r});
  e.respondWith(Promise.race([net.catch(()=>null),new Promise(r=>setTimeout(r,4000,null))]).then(async r=>r||await hit()||net))});
