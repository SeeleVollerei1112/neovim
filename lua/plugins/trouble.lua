---@type LazySpec
return {
  "folke/trouble.nvim",
  cmd = "Trouble",
  opts = {
    modes = {
      qflist = { focus = true },
      loclist = { focus = true },
    },
  },
}
