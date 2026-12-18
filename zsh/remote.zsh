# 원격 맥에 붙기 (tmux 세션에 바로 attach, 없으면 만든다)
#
# 접속할 곳 · 세션 이름은 ~/.zshrc.local (git 에 안 올라감) 에서 정한다:
#   export DEV_HOST=studio     # ~/.ssh/config 의 Host 별칭 (또는 user@host)
#   export DEV_SESSION=main    # 붙을 tmux 세션 이름
: ${DEV_HOST:=studio}
: ${DEV_SESSION:=main}

# st  : mosh. 와이파이가 바뀌거나 잠자기에서 깨도 끊기지 않는다.
#       다만 mosh 는 숨긴 링크(OSC 8)를 안 넘겨서, 링크는 Ctrl+A u 로 고른다(원격이면 클립보드로 복사).
# sts : ssh. 끊기면 다시 쳐야 하지만, 두 줄로 접힌 링크도 Shift+클릭으로 이 맥 브라우저에서 열린다.
# mosh-server · tmux 는 원격의 비대화형 PATH 에 없어서 Homebrew 경로를 직접 준다.
alias st='mosh --server=/opt/homebrew/bin/mosh-server "$DEV_HOST" -- /opt/homebrew/bin/tmux new -A -s "$DEV_SESSION"'
alias sts='ssh -t "$DEV_HOST" /opt/homebrew/bin/tmux new -A -s "$DEV_SESSION"'
