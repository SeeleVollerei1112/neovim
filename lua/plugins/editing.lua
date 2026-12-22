---@type LazySpec
return {
  {
    "nvim-mini/mini.align",
    main = "mini.align",
    keys = { { "ga", mode = { "n", "x" } }, { "gA", mode = { "n", "x" } } },
    opts = {},
  },
  {
    "kkoomen/vim-doge",
    event = "User AstroFile",
    cmd = "DogeGenerate",
    build = ":call doge#install({'headless': 1})",
    init = function()
      vim.g.doge_mapping = "<Leader>cD"
      vim.g.doge_doc_standard_lua = "ldoc"
      vim.g.doge_mapping_comment_jump_forward = "<M-n>"
      vim.g.doge_mapping_comment_jump_backward = "<M-p>"
    end,
  },
}
