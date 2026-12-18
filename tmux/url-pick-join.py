"""url-pick.sh 도우미: 칸 글에서 링크를 뽑아 최신(아래쪽)부터 한 줄씩 낸다.

    python3 -I url-pick-join.py <칸 폭> <OSC 8 원문 파일>   (표준 입력 = 보이는 글)

1. OSC 8 링크(Claude 등이 글자에 숨겨 붙인 주소): tmux capture-pane -e 원문에서 주소를 그대로 꺼낸다.
   글자가 여러 줄로 접히거나 앞부분이 화면 밖이어도 숨은 주소는 온전하다. 가장 믿을 만해서 먼저 낸다.
2. 보이는 글 속 주소: 첫 줄이 「#W=<폭>」이면 그 폭을 쓴다(nvim 터미널 폭).
   줄이 오른쪽 끝까지 찼고(화면 폭 기준, 한글은 2칸) 주소로 끝나면 다음 줄 앞부분을 이어 붙인다.
   끝까지 찼는데 다음 줄이 이어지지 않으면 잘린 주소로 보고 뺀다.
   1번에서 이미 나온 주소, 그 주소의 앞부분(잘린 조각)은 뺀다.
"""

import re
import sys
import unicodedata

URLC = r"[A-Za-z0-9._~:/?#@!$&*+,;=%-]"
URL = re.compile(r"https?://" + URLC + r"+")
URL_END = re.compile(r"https?://" + URLC + r"+$")
CONT = re.compile(r"^\s*(?:│\s*)?(" + URLC + r"+)(.*)$")
OSC8 = re.compile(r"\x1b\]8;[^;\x1b\x07]*;([^\x1b\x07]*)(?:\x1b\\|\x07)")


def width(s):
    w = 0
    for c in s:
        if unicodedata.combining(c):
            continue
        w += 2 if unicodedata.east_asian_width(c) in ("W", "F") else 1
    return w


def at_edge(line, cols):
    """마지막 화면 줄이 오른쪽 끝(2칸 여유)까지 찼나. -J 로 이어진 긴 줄은 마지막 조각만 본다."""
    w = width(line.rstrip())
    if w == 0:
        return False
    last = w % cols or cols
    return last >= cols - 2


def newest_first(items):
    seen, out = set(), []
    for u in reversed(items):
        if u not in seen:
            seen.add(u)
            out.append(u)
    return out


def osc8_urls(raw):
    return newest_first([u for u in OSC8.findall(raw) if u.startswith(("http://", "https://"))])


def text_urls(text, cols):
    lines = text.split("\n")
    if lines and lines[0].startswith("#W="):
        cols = int(lines[0][3:])
        lines = lines[1:]

    joined = []
    i = 0
    while i < len(lines):
        cur = lines[i].rstrip()
        while cur and URL_END.search(cur) and at_edge(lines[i], cols):
            nxt = lines[i + 1] if i + 1 < len(lines) else ""
            m = CONT.match(nxt)
            if not m:
                cur = URL_END.sub("", cur)
                break
            cur += m.group(1)
            i += 1
            if m.group(2).strip():
                cur += " " + m.group(2)
                break
        joined.append(cur)
        i += 1

    found = []
    for line in joined:
        for u in URL.findall(line):
            u = u.rstrip(".,;:!?")
            if HOST_OK.match(u):
                found.append(u)
    return newest_first(found)


# 보이는 글에서 뽑은 주소는 도메인이 온전할 때만 낸다(예전 좁은 화면에서 잘린 「https://vikieditor.p」 같은 조각 빼기).
HOST_OK = re.compile(
    r"^https?://(?:localhost|\d{1,3}(?:\.\d{1,3}){3}|(?:[A-Za-z0-9-]+\.)+[A-Za-z]{2,})(?::\d+)?(?:[/?#]|$)"
)


def main():
    cols = int(sys.argv[1]) if len(sys.argv) > 1 else 80
    raw = ""
    if len(sys.argv) > 2:
        with open(sys.argv[2], encoding="utf-8", errors="replace") as f:
            raw = f.read()
    text = sys.stdin.read()

    linked = osc8_urls(raw)
    out = list(linked)
    for u in text_urls(text, cols):
        if u in out or any(full.startswith(u) for full in linked):
            continue
        out.append(u)
    for u in out:
        print(u)


main()
