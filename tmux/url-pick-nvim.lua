-- url-pick.sh 가 nvim 서버에 물어 읽는다: 지금 탭에 보이는 터미널 창들의 글.
-- 첫 줄 「#W=<폭>」 은 터미널 폭(줄이 오른쪽 끝까지 찼는지 볼 때 쓴다). 터미널 창이 여럿이면 가장 좁은 폭.
local out, width = {}, nil
for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
  local b = vim.api.nvim_win_get_buf(w)
  if vim.bo[b].buftype == 'terminal' then
    local info = vim.fn.getwininfo(w)[1]
    local cols = info.width - info.textoff
    if not width or cols < width then width = cols end
    vim.list_extend(out, vim.api.nvim_buf_get_lines(b, 0, -1, false))
  end
end
if not width then return '' end
return '#W=' .. width .. '\n' .. table.concat(out, '\n')
