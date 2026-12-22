local function jump_with_two_labels(opts)
  local first_key
  opts.label = {
    uppercase = false,
    style = "inline",
    before = true,
    after = false,
    format = function(label)
      local text = first_key and label.match.label or label.match.pair
      return { { "[" .. text .. "]", label.hl_group } }
    end,
  }
  opts.labeler = function(matches, state)
    local keys = state:labels()
    local candidates = require("flash.labeler").new(state):filter()
    for _, match in ipairs(matches) do
      match.label = false
      match.highlight = false
    end
    for index, match in ipairs(candidates) do
      local prefix = keys[math.floor((index - 1) / #keys) + 1]
      if not prefix then break end
      if not first_key or prefix == first_key then
        local suffix = keys[(index - 1) % #keys + 1]
        match.pair = prefix .. suffix
        match.label = first_key and suffix or prefix
        match.highlight = true
      end
    end
  end

  local state = require("flash.state").new(opts)
  if #state.results > 0 then first_key = state:get_char() end
  local match
  if first_key and state:find { label = first_key } then
    state:update { force = true }
    local second_key = state:get_char()
    if second_key then match = state:find { label = second_key } end
  end

  state:hide()
  if match then
    state:jump(match)
  else
    state:restore()
    vim.api.nvim_input "<Esc>"
  end
end

local function label_motion(key, desc, direction, target)
  return {
    "<leader><leader>" .. key,
    function()
      local row, col = unpack(vim.api.nvim_win_get_cursor(0))
      local comparison = direction == "forward" and ">" or "<"
      local lines = "\\%" .. comparison .. row .. "l"
      local pattern
      local action

      -- Give j/k targets on other lines only.
      if target == "line" then
        pattern = "^" .. lines .. [[\%(\s*\zs\S\|\ze\s*$\)]]
        if vim.fn.mode(1):sub(1, 2) == "no" then
          action = function(match)
            vim.cmd "normal! V"
            vim.api.nvim_win_set_cursor(match.win, match.pos)
          end
        end
      else
        local columns = "\\%" .. row .. "l\\%" .. comparison .. (col + 1) .. "c"
        local direction_limit = [[\%(]] .. lines .. [[\|]] .. columns .. [[\)]]
        local boundary = target == "word_start" and [[\<.]] or [[.\>]]
        pattern = direction_limit .. [[\%(]] .. boundary .. [[\|^$\)]]
      end

      jump_with_two_labels {
        mode = direction,
        pattern = pattern,
        search = { mode = "search", max_length = 0 },
        jump = { inclusive = target == "word_end" },
        action = action,
      }
    end,
    mode = { "n", "x", "o" },
    desc = desc,
  }
end

---@type LazySpec
return {
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {
      modes = {
        search = { enabled = true },
        char = { enabled = false },
        forward = { search = { forward = true, wrap = false, multi_window = false } },
        backward = { search = { forward = false, wrap = false, multi_window = false } },
      },
    },
    keys = {
      { "s", function() require("flash").jump { mode = "forward" } end, mode = { "n", "x", "o" }, desc = "Flash forward" },
      { "S", function() require("flash").jump { mode = "backward" } end, mode = { "n", "o" }, desc = "Flash backward" },
      -- nvim-surround uses S and gS in Visual mode.
      { "<leader>S", function() require("flash").jump { mode = "backward" } end, mode = "x", desc = "Flash backward" },
      { "gs", function() require("flash").jump() end, mode = { "n", "x", "o" }, desc = "Flash across windows" },
      label_motion("j", "Flash line down", "forward", "line"),
      label_motion("k", "Flash line up", "backward", "line"),
      label_motion("w", "Flash next word start", "forward", "word_start"),
      label_motion("e", "Flash next word end", "forward", "word_end"),
      label_motion("ge", "Flash previous word end", "backward", "word_end"),
      label_motion("b", "Flash previous word start", "backward", "word_start"),
      {
        "<leader><leader>s",
        function() require("flash").jump { search = { mode = "exact", multi_window = false, wrap = true } } end,
        mode = { "n", "x", "o" },
        desc = "Flash search in current window",
      },
      {
        "<leader><leader>/",
        function()
          require("flash").jump {
            mode = "search",
            search = { mode = "search", multi_window = false, wrap = true },
          }
        end,
        mode = { "n", "x", "o" },
        desc = "Flash regex search in current window",
      },
      {
        "<leader><leader>*",
        function()
          local word = vim.fn.expand "<cword>"
          if word == "" then return end
          require("flash").jump {
            mode = "search",
            pattern = [[\V\<]] .. vim.fn.escape(word, [[\]]) .. [[\>]],
            search = { mode = "search", multi_window = false, wrap = true, max_length = 0 },
            prompt = { enabled = false },
          }
        end,
        mode = { "n", "x", "o" },
        desc = "Flash word under cursor",
      },
    },
  },
}
