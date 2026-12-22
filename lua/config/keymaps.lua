local map = vim.keymap.set
-- Native escape sequences (subject to timeoutlen, unlike better-escape).
map("i", "jk", "<Esc>", { desc = "Escape insert mode" })
map("i", "kj", "<Esc>", { desc = "Escape insert mode" })

-- Native :move with boundary guards and count support. Visual moves are linewise.
local function move(direction, visual)
  local current = vim.fn.line "."
  local anchor = visual and vim.fn.line "v" or current
  local first, last = math.min(current, anchor), math.max(current, anchor)
  local count = vim.v.count1
  local delta = direction > 0 and math.min(count, vim.fn.line "$" - last) or math.min(count, first - 1)
  if delta == 0 then return "<Ignore>" end
  local target = direction > 0 and last + delta or first - delta - 1
  if visual then
    return (":<C-u>'<,'>move %d<CR>gv=gv"):format(target)
  end
  return ("<Cmd>move %d<CR>=="):format(target)
end
for key, direction in pairs { ["<M-j>"] = 1, ["<M-k>"] = -1 } do
  local desc = direction == 1 and "Move down" or "Move up"
  map("n", key, function() return move(direction, false) end, { expr = true, silent = true, desc = desc })
  map("x", key, function() return move(direction, true) end, { expr = true, silent = true, desc = desc .. " (selection)" })
end

map("n", "<leader>xD", function()
  vim.diagnostic.setqflist { open = false }
  vim.cmd "Trouble qflist open"
end, { desc = "Diagnostics to quickfix" })
map("n", "<leader>xd", function()
  vim.diagnostic.setloclist { open = false }
  vim.cmd "Trouble loclist open"
end, { desc = "Diagnostics to location list" })
map("n", "<leader>xQ", function() require("snacks").picker.qflist() end, { desc = "Search quickfix" })
map("n", "<leader>xL", function() require("snacks").picker.loclist() end, { desc = "Search location list" })
-- Native gx handles LSP documentLink; gra uses vim.ui.select (Snacks).
