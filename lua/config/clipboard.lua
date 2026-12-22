-- Preserve the previous WSL clipboard provider, but never activate it on native Linux/Windows.
if vim.fn.has "wsl" == 1 and vim.fn.executable "clip.exe" == 1 and vim.fn.executable "powershell.exe" == 1 then
  local paste = 'powershell.exe -c [Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace("`r", ""))'
  vim.g.clipboard = {
    name = "WslClipboard",
    copy = { ["+"] = "clip.exe", ["*"] = "clip.exe" },
    paste = { ["+"] = paste, ["*"] = paste },
    cache_enabled = 0,
  }
end
