---@type LazySpec
return {
  "AstroNvim/astrocore",
  ---@type AstroCoreOpts
  opts = {
    features = {
      large_buf = { size = 1024 * 500, lines = 10000 },
      autopairs = true,
      cmp = true,
      -- v7 replaces the old diagnostics_mode field.
      diagnostics = { virtual_text = true, virtual_lines = false },
      highlighturl = true,
      notifications = false, -- original preference; set true for Snacks notifications at startup
    },
    diagnostics = { virtual_text = true, underline = true },
    options = {
      opt = {
        relativenumber = true,
        number = true,
        spell = false,
        signcolumn = "auto",
        wrap = true,

        -- PowerShell 7 配置
        shell = "pwsh",
        shellcmdflag = "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command "
          .. "[Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();"
          .. "$PSDefaultParameterValues['Out-File:Encoding']='utf8';"
          .. "$PSStyle.OutputRendering='PlainText';",
        shellpipe = "> %s 2>&1",
        shellquote = "",
        shellxquote = "",
        shelltemp = false,
      },
    },
    treesitter = {
      auto_install = false,
      -- Keep AstroNvim and render-markdown's parser requirements.
    },
    mappings = {
      n = {
        L = { function() require("astrocore.buffer").nav(vim.v.count1) end, desc = "Next buffer" },
        H = { function() require("astrocore.buffer").nav(-vim.v.count1) end, desc = "Previous buffer" },
        ["<Leader>bD"] = {
          function()
            require("astroui.status.heirline").buffer_picker(
              function(bufnr) require("astrocore.buffer").close(bufnr) end
            )
          end,
          desc = "Pick to close",
        },
        ["<Leader>b"] = { desc = "Buffers" },
        ["<Leader>xq"] = { "<Cmd>Trouble qflist toggle<CR>", desc = "Quickfix List (Trouble)" },
        ["<Leader>xl"] = { "<Cmd>Trouble loclist toggle<CR>", desc = "Location List (Trouble)" },
        ["<Leader>xx"] = { "<Cmd>Trouble diagnostics toggle<CR>", desc = "Diagnostics (Trouble)" },
        ["<Leader>lg"] = {
          function()
            if vim.fn.executable "lazygit" == 1 then
              vim.api.nvim_feedkeys(vim.keycode((vim.g.mapleader or " ") .. "gg"), "m", false)
            else
              vim.notify("Install lazygit first", vim.log.levels.WARN)
            end
          end,
          desc = "LazyGit",
        },
      },
    },
  },
}
