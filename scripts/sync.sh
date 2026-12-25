#!/usr/bin/env bash
# คัดลอก www/ (ต้นฉบับ) ไปโฟลเดอร์หลักและ docs/  ไม่ลบไฟล์ที่ปลายทาง
set -euo pipefail
cd "$(dirname "$0")/.."
cp -R www/. .
# docs/ ไม่มีชุดอ่านตัวหนังสือ (ui/ocr) เหมือนที่เป็นมา
tar -C www --exclude=./ui/ocr -cf - . | tar -C docs -xf -
