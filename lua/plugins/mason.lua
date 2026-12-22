---@type LazySpec
return {
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    opts = {
      ensure_installed = {
        "lua-language-server",
        -- "stylua", -- optional: if enabled, configure formatting source separately
      },
    },
  },
}
