local wezterm = require("wezterm")
local config = wezterm.config_builder()
local act = wezterm.action

config.font = wezterm.font_with_fallback({
	"FiraCode Nerd Font",
	"D2Coding",
})
config.font_size = 14



-- Cmd+클릭 = 링크 열기 (tmux 마우스 모드 · mosh 에서도)
config.mouse_bindings = {
	{ event = { Down = { streak = 1, button = "Left" } }, mods = "CMD", action = act.Nop, mouse_reporting = true },
	{ event = { Up = { streak = 1, button = "Left" } }, mods = "CMD", action = act.OpenLinkAtMouseCursor, mouse_reporting = true },
	{ event = { Up = { streak = 1, button = "Left" } }, mods = "CMD", action = act.OpenLinkAtMouseCursor },
}

-- ssh/mosh 탭에서 Ctrl+V: 이 맥 클립보드에 이미지가 있으면 원격 /tmp/wezterm-clip/ 로 올리고 경로를 입력한다
-- (원격 Claude 는 이미지 경로를 첨부로 받는다). 이미지가 없거나 로컬 탭이면 원래 Ctrl+V 그대로.
local function remote_host(pane)
  local ok, info = pcall(function() return pane:get_foreground_process_info() end)
  if not ok or not info or not info.argv then return nil end
  local name = (info.argv[1] or ""):match("([^/]+)$") or ""
  if name ~= "ssh" and name ~= "mosh-client" then return nil end
  for i = 2, #info.argv do
    local a = info.argv[i]
    if a:find("@") then return a end
  end
  for i = 2, #info.argv do
    local a = info.argv[i]
    if not a:match("^%-") then return a end
  end
  return nil
end

config.keys = config.keys or {}
table.insert(config.keys, {
  key = "v",
  mods = "CTRL",
  action = wezterm.action_callback(function(window, pane)
    local host = remote_host(pane)
    if host then
      local ok, out = wezterm.run_child_process({
        os.getenv("HOME") .. "/.config/wezterm/remote-img-paste.sh", host,
      })
      if ok and out and out ~= "" then
        pane:send_text(out .. " ")
        return
      end
    end
    window:perform_action(wezterm.action.SendKey({ key = "v", mods = "CTRL" }), pane)
  end),
})

return config
