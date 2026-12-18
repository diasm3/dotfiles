#!/bin/bash
# WezTerm Ctrl+V 도우미: 이 맥 클립보드의 이미지를 ssh/mosh 원격 맥으로 올리고 원격 경로를 출력한다.
#   remote-img-paste.sh <user@host 또는 ssh 별칭>
# 클립보드에 이미지가 없으면 exit 2 (WezTerm 이 원래 Ctrl+V 를 보낸다).
export PATH=/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin
host="$1"
[ -n "$host" ] || exit 3
osascript -e 'clipboard info' 2>/dev/null | grep -q -E 'PNGf|TIFF' || exit 2
ts=$(date +%Y%m%d-%H%M%S)
tmp=$(mktemp -d)
f="$tmp/clip-$ts.png"
osascript -e "set f to open for access POSIX file \"$f\" with write permission" \
  -e 'try' -e 'write (the clipboard as «class PNGf») to f' -e 'on error' \
  -e 'write (the clipboard as TIFF picture) to f' -e 'end try' -e 'close access f' >/dev/null 2>&1
[ -s "$f" ] || { rm -rf "$tmp"; exit 2; }
remote="/tmp/wezterm-clip/clip-$ts.png"
ssh -o BatchMode=yes -o ConnectTimeout=5 "$host" "mkdir -p /tmp/wezterm-clip && cat > $remote" < "$f" || { rm -rf "$tmp"; exit 4; }
rm -rf "$tmp"
printf '%s' "$remote"
