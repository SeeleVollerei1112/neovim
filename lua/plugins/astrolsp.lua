---@type LazySpec
return {
  "AstroNvim/astrolsp",
  ---@type AstroLSPOpts
  opts = {
    features = { codelens = true, inlay_hints = true, semantic_tokens = true },
    formatting = { format_on_save = { enabled = true }, timeout_ms = 1000 },
    config = {
      lua_ls = {
        settings = { Lua = { hint = { enable = true, arrayIndex = "Disable" } } },
      },
    },
    mappings = {
      n = { gl = { function() vim.diagnostic.open_float() end, desc = "Hover diagnostics" } },
    },
    -- Reference highlights are provided by Snacks.words (avoid duplicate autocmds).
  },
}
