#!/usr/bin/env bash
# ตรวจก่อนส่งงาน: สำเนาตรงกัน, JSON ถูกต้อง, สคริปต์ในหน้าเว็บไม่ผิดไวยากรณ์
set -uo pipefail
cd "$(dirname "$0")/.."
bad=0
while IFS= read -r -d '' f; do
  r=${f#www/}
  cmp -s "$f" "$r" || { echo "ไม่ตรงกัน: $r (รัน scripts/sync.sh)"; bad=1; }
  case $r in ui/ocr/*) ;; *) cmp -s "$f" "docs/$r" || { echo "ไม่ตรงกัน: docs/$r (รัน scripts/sync.sh)"; bad=1; };; esac
done < <(find www -type f -print0)
node - <<'J' || bad=1
const fs=require('fs'),vm=require('vm'),p=require('path');let bad=0;
const walk=d=>fs.readdirSync(d,{withFileTypes:true}).flatMap(e=>e.isDirectory()?walk(p.join(d,e.name)):[p.join(d,e.name)]);
for(const f of walk('www')){
  try{
    if(/\.(json|webmanifest)$/.test(f))JSON.parse(fs.readFileSync(f,'utf8'));
    if(f.endsWith('trip-sw.js'))new vm.Script(fs.readFileSync(f,'utf8'),{filename:f});
    if(f.endsWith('.html'))for(const m of fs.readFileSync(f,'utf8').matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)){
      if(/\bsrc=|type=["']?(module|application)/i.test(m[1]))continue;
      new vm.Script(m[2],{filename:f});
    }
  }catch(e){console.log('ผิด: '+f+': '+e.message);bad=1}
}
process.exit(bad);
J
[ $bad = 0 ] && echo "ผ่านทั้งหมด"
exit $bad
