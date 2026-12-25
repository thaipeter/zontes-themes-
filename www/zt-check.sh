#!/bin/sh
# ZT Rider: ตรวจจอรถ (อ่านอย่างเดียว) เวอร์ชัน 1
# ใช้ในแอป iSH (iPhone) หรือ Termux (Android)
#   ขั้น 1 ตอนมีเน็ต:        sh zt-check.sh prep
#   ขั้น 2 ต่อ Wi-Fi จอรถแล้ว: sh zt-check.sh
# สคริปต์นี้แค่เชื่อมต่อแล้วอ่าน ไม่ส่งไฟล์ ไม่เขียน ไม่ลบ ไม่ตั้งค่าอะไรในรถ
# ไม่เดารหัสผ่าน และไม่ส่งผลไปที่ไหน ผลเก็บในเครื่องคุณ
set -u
VER=1
PORTS="21 22 23 53 80 443 554 1883 5000 5555 6000 7000 8000 8080 8081 8443 8888 9000 9999 10000 12345"
GUESS="192.168.1.1 192.168.0.1 192.168.4.1 192.168.43.1 192.168.2.1 192.168.10.1 192.168.100.1 10.0.0.1 172.16.0.1"
HTTP="80 8000 8080 8081 8888 9000 443 8443"

if [ "${1:-}" = "prep" ]; then
  echo "กำลังลงเครื่องมือ (ต้องมีเน็ต ทำครั้งเดียว)..."
  if command -v apk >/dev/null 2>&1; then
    apk add --no-progress netcat-openbsd curl >/dev/null 2>&1 && echo "ลงตัวเชื่อมต่อแล้ว" || echo "ลงตัวเชื่อมต่อไม่สำเร็จ ลองเช็กเน็ตแล้วรันใหม่"
    apk add --no-progress android-tools >/dev/null 2>&1 && echo "ลงตัวอ่านข้อมูล Android แล้ว" || echo "ไม่มีตัวอ่านข้อมูล Android ในเครื่องนี้ ไม่เป็นไร ข้ามได้"
  elif command -v pkg >/dev/null 2>&1; then
    pkg install -y netcat-openbsd curl android-tools >/dev/null 2>&1 && echo "ลงครบแล้ว" || echo "ลงไม่ครบ ลองเช็กเน็ตแล้วรันใหม่"
  else
    echo "ไม่รู้จักเครื่องนี้ ใช้แอป iSH (iPhone) หรือ Termux (Android)"; exit 1
  fi
  echo "เสร็จแล้ว ตอนอยู่ที่รถ: เปิดรถ ต่อ Wi-Fi ของจอรถ แล้วพิมพ์  sh zt-check.sh"
  exit 0
fi

command -v nc >/dev/null 2>&1 || { echo "ยังไม่มีตัวเชื่อมต่อ ต่อเน็ตแล้วรัน  sh zt-check.sh prep  ก่อน"; exit 1; }
OUT="$HOME/zt-check-$(date +%Y%m%d-%H%M).txt"
: > "$OUT"
say(){ printf '%s\n' "$*"; printf '%s\n' "$*" >> "$OUT"; }
open_(){ nc -z -w 2 "$1" "$2" >/dev/null 2>&1; }
clean(){ tr -cd '[:print:]\n' | head -c "${1:-300}"; }

echo "ZT Rider ตรวจจอรถ v$VER (อ่านอย่างเดียว)"
echo "ถ้าเครื่องถามว่าให้ค้นหาอุปกรณ์ในเครือข่ายได้ไหม ให้กดอนุญาต"
echo
printf "ใส่เลข Router จาก ตั้งค่า > Wi-Fi > (i) ของ Wi-Fi รถ หรือกด Enter ให้หาเอง: "
read -r H || H=""
if [ -z "$H" ] && command -v ip >/dev/null 2>&1; then H=$(ip route 2>/dev/null | awk '/default/{print $3; exit}'); fi
if [ -z "$H" ]; then
  echo "กำลังหาจอรถ..."
  for g in $GUESS; do for p in 80 22 23 5555 8080; do if open_ "$g" "$p"; then H=$g; break 2; fi; done; done
fi
[ -n "$H" ] || { say "หาจอรถไม่เจอ เช็กว่าต่อ Wi-Fi ของรถอยู่ แล้วลองใส่เลข Router เอง"; exit 1; }

say "=== ZT Rider ตรวจจอรถ v$VER ==="
say "เวลา: $(date '+%Y-%m-%d %H:%M')"
say "ที่อยู่จอรถ: $H"
OPEN=""
echo "กำลังดูว่าจอเปิดช่องไหนบ้าง (ราว 30 วินาที)..."
for p in $PORTS; do open_ "$H" "$p" && OPEN="$OPEN $p"; done
say "ช่องที่เปิด:${OPEN:- ไม่มี}"
for p in $OPEN; do
  say ""
  say "--- ช่อง $p ---"
  case " $HTTP " in
    *" $p "*)
      s=http; [ "$p" = 443 ] || [ "$p" = 8443 ] && s=https
      if command -v curl >/dev/null 2>&1; then
        curl -ksS -m 5 -o /dev/null -D - "$s://$H:$p/" 2>&1 | clean 600 | while IFS= read -r l; do say "  $l"; done
        t=$(curl -ks -m 5 "$s://$H:$p/" 2>/dev/null | clean 4000 | tr '\n' ' ' | sed -n 's/.*<[Tt][Ii][Tt][Ll][Ee][^>]*>\([^<]*\)<.*/\1/p' | head -c 120)
        [ -n "$t" ] && say "  ชื่อหน้าเว็บ: $t"
      fi ;;
    *)
      b=$(nc -w 3 "$H" "$p" </dev/null 2>/dev/null | clean 200 | tr '\n' ' ')
      say "  ข้อความต้อนรับ: ${b:-(เงียบ)}"
      case "$p" in 22) say "  น่าจะเป็น SSH";; 23) say "  น่าจะเป็น Telnet";; 21) say "  น่าจะเป็น FTP";; 5555) say "  น่าจะเป็น ADB (Android)";; esac ;;
  esac
done

case " $OPEN " in *" 5555 "*)
  if command -v adb >/dev/null 2>&1; then
    echo
    printf "จออาจเป็น Android ให้อ่านรุ่นและเวอร์ชันเพิ่มไหม (อ่านอย่างเดียว) [y/N]: "
    read -r a || a=""
    if [ "$a" = y ] || [ "$a" = Y ]; then
      D="$H:5555"
      adb connect "$D" >/dev/null 2>&1
      sh_(){ adb -s "$D" shell "$1" 2>/dev/null | clean "${2:-400}"; }
      if [ -n "$(sh_ 'echo ok')" ]; then
        say ""
        say "--- ข้อมูลระบบจอ ---"
        for k in ro.product.brand ro.product.model ro.product.device ro.build.version.release ro.build.display.id ro.build.date ro.product.cpu.abi; do say "  $k = $(sh_ "getprop $k" 120 | tr -d '\r')"; done
        say "  จอ: $(sh_ 'wm size' 80 | tr -d '\r')"
        say "  พื้นที่:"; sh_ 'df -h /data /system 2>/dev/null || df /data' 400 | while IFS= read -r l; do say "    $l"; done
        say "  แอปหน้าจอ (launcher):"
        sh_ "pm list packages -f 2>/dev/null | grep -iE 'launcher|dash|cluster|zontes|meter'" 2000 | tr -d '\r' | while IFS= read -r l; do
          f=$(printf '%s' "$l" | sed 's/^package://; s/=[^=]*$//')
          m=$(sh_ "md5sum '$f' 2>/dev/null" 80 | awk '{print substr($1,1,8)}')
          say "    $l  md5:${m:-?}"
        done
      else
        say "อ่านข้อมูล Android ไม่ได้ (จออาจไม่ยอมให้อ่าน) ไม่เป็นไร ส่งผลที่มีมาก่อนได้"
      fi
      adb disconnect "$D" >/dev/null 2>&1
    fi
  fi ;;
esac

say ""
say "=== จบ ไม่ได้เขียนหรือแก้อะไรในรถ ==="
if [ -e /dev/clipboard ] && cat "$OUT" > /dev/clipboard 2>/dev/null; then
  echo "คัดลอกผลไว้แล้ว เอาไปวางส่งในแชทได้เลย"
else
  echo "ผลเก็บไว้ที่ $OUT  ลากเลือกข้อความด้านบนแล้วคัดลอกส่งในแชทได้"
fi
