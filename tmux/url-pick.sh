#!/bin/bash
# tmux 「Ctrl+A u」 링크 고르기.
# 지금 칸에 보이는 글에서 링크만 뽑아 아래쪽(최신)부터 보여 주고 fzf 로 고른다.
#   url-pick.sh <pane_id> <auto|open|copy|list> [client_name]
#   auto : 누른 화면이 ssh · mosh 원격이면 copy, 그 맥 앞이면 open (기본, 두 맥 다 이걸로 묶음)
#   open : Enter = 브라우저로 열기, Ctrl+Y = 복사
#   copy : Enter = 지금 보고 있는 컴퓨터의 클립보드로 복사(OSC 52)
#   list : 뽑은 링크만 출력(시험용)
#
# 글 읽는 곳
#   - OSC 8 링크: 글자에 숨겨 붙은 주소(Claude 가 링크를 이렇게 그린다). 가장 먼저, 그대로 쓴다.
#   - nvim 칸: nvim 서버에 물어 지금 탭에 보이는 터미널 창의 글을 받는다(url-pick-nvim.lua).
#     tmux 화면으로 읽으면 nvim 옆 창 · 테두리가 섞이고 칸 끝이 터미널 끝과 달라 주소가 잘린다.
#   - 전체 화면 프로그램(Claude 등, alternate screen): 지금 화면만. 지나간 기록은 예전 화면 찌꺼기라 주소가 섞인다.
#   - 셸: 지나간 기록까지(-S -5000), tmux 가 접은 줄은 -J 로 잇는다.
# 칸 폭에서 줄이 바뀐 긴 주소를 잇는 일과 잘린 주소 빼기는 url-pick-join.py 가 한다(한글 2칸 폭 계산 때문에 파이썬).
export PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin

pane="$1"
mode="${2:-auto}"
client="$3"
here="$(cd "$(dirname "$0")" && pwd)"

# auto: 누른 화면이 ssh · mosh 로 붙어 있으면(원격) 복사, 그 맥 앞에 앉아 있으면 열기.
# 원격에서 열면 브라우저가 이 맥 화면에 떠서 보이지 않는다.
is_remote_client() {
  local p cmd i
  p=$(tmux display -p -c "$client" '#{client_pid}' 2>/dev/null)
  for i in 1 2 3 4 5 6 7 8; do
    [ -z "$p" ] || [ "$p" -le 1 ] && return 1
    cmd=$(ps -o command= -p "$p" 2>/dev/null)
    case "$cmd" in *sshd*|*mosh-server*) return 0 ;; esac
    p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
  done
  return 1
}
if [ "$mode" = auto ]; then
  if [ -n "$client" ] && is_remote_client; then mode=copy; else mode=open; fi
fi

desc() { local c; for c in $(pgrep -a -P "$1"); do echo "$c"; desc "$c"; done; }

nvim_text() {
  local root sock c s tmp
  root=$(tmux display -p -t "$pane" '#{pane_pid}')
  tmp=$(getconf DARWIN_USER_TEMP_DIR 2>/dev/null)
  for c in $(desc "$root"); do
    for s in "${tmp}nvim.$USER"/*/"nvim.$c.0"; do [ -S "$s" ] && sock="$s"; done
  done
  [ -n "$sock" ] || return 1
  nvim --server "$sock" --remote-expr "luaeval('dofile(\"$here/url-pick-nvim.lua\")')" 2>/dev/null
}

pane_text() {
  local cmd alt
  cmd=$(tmux display -p -t "$pane" '#{pane_current_command}')
  alt=$(tmux display -p -t "$pane" '#{alternate_on}')
  if [ "$cmd" = nvim ] && nvim_text; then return; fi
  if [ "$alt" = 1 ]; then
    tmux capture-pane -p -J -t "$pane"
  else
    tmux capture-pane -p -J -S -5000 -t "$pane"
  fi
}

# OSC 8 링크 원문(글자에 숨은 주소). Claude 는 링크를 이렇게 그려서, 접힌 줄 · 화면 밖 앞부분과 상관없이 주소가 온전하다.
raw=$(mktemp -t url-pick)
trap 'rm -f "$raw"' EXIT
if [ "$(tmux display -p -t "$pane" '#{alternate_on}')" = 1 ]; then
  tmux capture-pane -p -e -J -t "$pane" > "$raw"
else
  tmux capture-pane -p -e -J -S -5000 -t "$pane" > "$raw"
fi
urls=$(pane_text | python3 -I "$here/url-pick-join.py" "$(tmux display -p -t "$pane" '#{pane_width}')" "$raw")

if [ "$mode" = list ]; then
  printf '%s\n' "$urls"
  exit 0
fi

msg() { if [ -n "$client" ]; then tmux display-message -c "$client" "$1"; else tmux display-message "$1"; fi; }

if [ -z "$urls" ]; then
  echo "이 칸에서 링크를 못 찾았어요."
  sleep 1.2
  exit 0
fi

if [ "$mode" = open ]; then
  header="Enter 브라우저로 열기    Ctrl+Y 복사    Esc 닫기"
else
  header="Enter 지금 보는 컴퓨터 클립보드로 복사(원격 접속)    Esc 닫기"
fi

picked=$(printf '%s\n' "$urls" | fzf --no-sort --reverse --prompt='링크> ' --header="$header" --expect=ctrl-y)
key=$(printf '%s\n' "$picked" | sed -n 1p)
url=$(printf '%s\n' "$picked" | sed -n 2p)
[ -z "$url" ] && exit 0

if [ "$mode" = open ] && [ "$key" != ctrl-y ]; then
  open "$url"
  msg "열었어요: $url"
else
  if [ -n "$client" ]; then tmux set-buffer -w -t "$client" -- "$url"; else tmux set-buffer -w -- "$url"; fi
  [ "$mode" = open ] && printf '%s' "$url" | pbcopy
  msg "복사했어요: $url"
fi
