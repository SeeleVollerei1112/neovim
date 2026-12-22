-- AstroNvim v7 template bootstrap, with an early platform-specific clipboard setup.
require "config.clipboard"
-- rex
if vim.env.TERM_PROGRAM == "rex" then vim.env.SNACKS_GHOSTTY = "true" end
-- Windows MSIX 应用执行别名兼容处理
if vim.fn.has "win32" == 1 then
  local windows_apps = vim.env.LOCALAPPDATA .. "/Microsoft/WindowsApps"

  for _, exe in ipairs { "pwsh.exe", "magick.exe" } do
    local alias = windows_apps .. "/" .. exe
    local target = vim.uv.fs_readlink(alias)

    if target and vim.fn.executable(target) == 1 then
      local dir = vim.fs.dirname(target)
      vim.env.PATH = dir .. ";" .. vim.env.PATH
    end
  end
end
local lazypath = vim.env.LAZY or vim.fn.stdpath "data" .. "/lazy/lazy.nvim"
if not (vim.env.LAZY or vim.uv.fs_stat(lazypath)) then
  local result = vim.fn.system {
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  }
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo(
      { { ("Error cloning lazy.nvim:\n%s\n"):format(result), "ErrorMsg" }, { "Press any key to exit...", "MoreMsg" } },
      true,
      {}
    )
    vim.fn.getchar()
    vim.cmd.quit()
  end
end
vim.opt.rtp:prepend(lazypath)
if not pcall(require, "lazy") then
  vim.api.nvim_echo(
    { { ("Unable to load lazy from: %s\n"):format(lazypath), "ErrorMsg" }, { "Press any key to exit...", "MoreMsg" } },
    true,
    {}
  )
  vim.fn.getchar()
  vim.cmd.quit()
end
require "lazy_setup"
require "polish"
