---@type LazySpec
return {
  {
    "AstroNvim/astrocore",
    opts = { treesitter = { ensure_installed = { "luau", "luadoc" } } },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    opts = { ensure_installed = { "luau-lsp" } },
  },
  {
    "AstroNvim/astrolsp",
    opts = { handlers = { luau_lsp = false } },
  },
  {
    "lopi-py/luau-lsp.nvim",
    lazy = false,
    main = "luau-lsp",
    opts = {
      platform = { type = "roblox" },
      types = { roblox_security_level = "None" },
      sourcemap = {
        enabled = true,
        autogenerate = true,
        rojo_path = "rojo",
        rojo_project_file = "default.project.json",
        sourcemap_file = "sourcemap.json",
        include_non_scripts = true,
      },
      plugin = { enabled = true, port = 3667 },
    },
  },
}
