-- UI2 is experimental. Set vim.g.personal_ui2 = false in init.lua to opt out.
if vim.g.personal_ui2 == false then return end
local function enable_ui2()
  local ok, ui2 = pcall(require, "vim._core.ui2")
  if ok and type(ui2.enable) == "function" then
    local enabled, err = pcall(ui2.enable)
    if not enabled then vim.schedule(function() vim.notify("UI2: " .. tostring(err), vim.log.levels.WARN) end) end
  end
end
if #vim.api.nvim_list_uis() > 0 then
  enable_ui2()
else
  vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = enable_ui2 })
end
