-- Rex 侧单文件配置。将本文件放到 Rex 的 init.lua 旁，加入 require("rex-draft-single")。
-- 需要同机的 Rex 与 Neovim 0.11+。不要在 Neovim 配置里 require 此文件。
-- 首次使用先在 Agent 空输入框测试“仅填入”。重复填入会追加，提交会带上原有输入。
-- 浮层最小化保留草稿，退出 Neovim 会丢弃未另存的内容。剪切后按 u 可撤销本地删除。
local config = {
  toggle = "ctrl+alt+g",                 -- 在 Agent 和草稿之间切换
  bounds = { 0.09, 0.53, 0.82, 0.42 }, -- 左、上、宽、高（占窗口比例）
  nvim = "nvim",                        -- 也可设为绝对路径
  send = "<leader>ds",                  -- 全文或选区
  cut = "<leader>dx",                   -- 仅选区，收到写入回执后剪切
  paste = "<leader>dp",                 -- 只填入，不提交
}
local send_action = "agent_draft_send"

-- Neovim 仅在打开草稿时执行此分支，按键只作用于当前草稿。
if type(vim) == "table" and vim.api then
  local api = vim.api
  vim.g.mapleader = " "
  vim.opt.runtimepath = { vim.env.VIMRUNTIME, vim.fn.stdpath("data") .. "/lazy/catppuccin" }
  vim.o.packpath = ""
  vim.o.termguicolors = true
  vim.o.clipboard = "unnamedplus"
  vim.cmd("syntax enable")
  require("catppuccin").setup({
    auto_integrations = false,
    compile_path = vim.fn.stdpath("cache") .. "/rex-draft-catppuccin",
  })
  vim.cmd.colorscheme("catppuccin")

  local function transmit(source, text, submit)
    if not text:find("%S") then error("草稿或选区为空", 0) end
    -- 纯数据走 stdin，提示词不进 shell、命令行或系统剪贴板。
    local args = { "rex", "do", send_action, "--block", source, "--args", "-", "--json" }
    local result = vim.system(args, {
      stdin = vim.json.encode({ source = source, text = text, submit = submit }),
      text = true,
    }):wait(4000)
    if result.code ~= 0 then
      local msg = vim.trim(result.stderr or "")
      error(msg ~= "" and msg or "Rex 超时或失败，请检查目标窗口再重试", 0)
    end
    -- 兼容直接结果和带 result 字段的响应。拒绝没有明确回执的“成功”。
    local ok, response = pcall(vim.json.decode, result.stdout or "")
    local function confirmed(r)
      return type(r) == "table" and (r.draft_written == true
        or (type(r.result) == "table" and r.result.draft_written == true))
    end
    if not ok or not confirmed(response) then
      error("未取得 Rex 写入回执，已保留原文。请检查目标窗口，避免重复提交", 0)
    end
  end

  local source = assert(vim.env.REX_BLOCK, "请在 Rex 浮层中启动草稿")
  assert(vim.fn.exists("*getregion") == 1, "请使用 Neovim 0.11 或更新版本")
  local buf = api.nvim_create_buf(false, true)
  api.nvim_win_set_buf(0, buf)
  api.nvim_buf_set_name(buf, "rex-draft://" .. source .. "/prompt.md")
  vim.bo[buf].bufhidden = "hide"
  vim.keymap.set("i", "jk", "<Esc>", { buffer = buf })
  vim.keymap.set("i", "kj", "<Esc>", { buffer = buf })
  vim.bo[buf].filetype = "markdown"
  vim.bo[buf].swapfile = false
  vim.bo[buf].undofile = false
  vim.wo.wrap, vim.wo.linebreak, vim.wo.spell = true, true, false
  vim.wo.number, vim.wo.relativenumber = false, false
  vim.wo.signcolumn = "no"
  local help = ("  Draft   %s 发   %s 剪切发   %s 填入   %s 收起  "):format(
    config.send, config.cut, config.paste, config.toggle)
  vim.wo.statusline = help:gsub("%%", "%%%%") .. "%= %l:%c  "

  local function send(submit, cut)
    local mode = vim.fn.mode()
    local visual = mode == "v" or mode == "V" or mode == "\22"
    if cut and not visual then return end
    local tick = api.nvim_buf_get_changedtick(buf)
    local anchor, cursor = vim.fn.getpos("v"), vim.fn.getpos(".")
    local lines
    if visual then
      lines = vim.fn.getregion(anchor, cursor, {
        type = mode, exclusive = vim.o.selection == "exclusive",
      })
    else
      lines = api.nvim_buf_get_lines(buf, 0, -1, false)
    end
    local ok, err = pcall(transmit, source, table.concat(lines, "\n"), submit)
    if not ok then
      vim.notify("原文已保留 · " .. tostring(err), vim.log.levels.ERROR)
      return
    end
    if visual then
      -- 等待回执时若发生编辑或焦点改变，保留文本，不猜测原范围。
      if api.nvim_get_current_buf() ~= buf or api.nvim_buf_get_changedtick(buf) ~= tick
        or vim.fn.mode() ~= mode or not vim.deep_equal(anchor, vim.fn.getpos("v"))
        or not vim.deep_equal(cursor, vim.fn.getpos(".")) then
        vim.notify("已写入终端，选区有变化，未删除", vim.log.levels.WARN)
        return
      end
      if cut then
        vim.cmd.normal({ args = { '"dd' }, bang = true }) -- 寄存器 d，可用 "dp 取回
      else
        vim.cmd.normal({ args = { "\27" }, bang = true })
      end
    end
    vim.notify(cut and '已写入终端并剪切 · u 撤销' or
      (submit and "已写入终端并附加回车" or "仅填入 · 请在 Agent 确认"))
  end

  local function map(modes, key, desc, submit, cut)
    vim.keymap.set(modes, key, function() send(submit, cut) end,
      { buffer = buf, silent = true, desc = desc })
  end
  map({ "n", "x" }, config.send, "发送全文或选区", true, false)
  map("x", config.cut, "剪切并发送选区", true, true)
  map({ "n", "x" }, config.paste, "填入全文或选区，不回车", false, false)
  vim.cmd.startinsert()
  return
end

-- Rex 通过 require 定位本模块。将同一个文件的绝对路径作为 Neovim 的启动参数，
-- 避免依赖项目工作目录，也不向 Neovim 的配置目录写入任何文件。
local path = debug.getinfo(1, "S").source:gsub("^@", "")
local function absolute(p)
  return p:sub(1, 1) == "/" or p:match("^%a:[/\\]") or p:sub(1, 2) == "\\\\"
end
if not absolute(path) then
  local root = (package.path or ""):match("^([^;]-)%?%.lua")
  assert(root and absolute(root), "请通过 Rex 的 init.lua 使用 require 加载本模块")
  path = root .. "rex-draft-single.lua"
end
local launch = { config.nvim, "-u", "NONE", "-i", "NONE", "--noplugin", "-c", ("lua dofile(%q)"):format(path) }
local terminal = "com.superlogical.terminal"
local prefix = "AgentDraft"

-- 用 Rex 的实际窗口结构查找草稿，重载配置后仍能找到已最小化的窗口。
local function panes()
  local view = assert(rex.session.view{})
  local result = {}
  for _, win in ipairs(view.windows or {}) do
    for _, layer in ipairs(win.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        local id = block.block_id or block.id
        result[id] = { id = id, label = block.label or "", window = win.window_id,
                       layer = layer.layer_id, floating = layer.kind == "floating" }
      end
    end
  end
  return result
end

local function agent(id)
  local p = assert(rex.block.call(terminal, "process", { block_id = id }))
  local fg = assert(p.foreground, "Rex 无法识别目标前台进程，未发送")
  local function identify(path)
    local name = (path or ""):lower():gsub("\\", "/"):match("([^/]+)$") or ""
    name = name:gsub("%.exe$", ""):gsub("%.js$", ""):gsub("%.mjs$", "")
    if name == "claude" or name == "codex" or name == "claude-code" then return true end
    return name:match("^codex%-x86_64%-") or name:match("^codex%-aarch64%-")
  end
  local script = (fg.script or ""):lower():gsub("\\", "/")
  assert(identify(fg.name) or identify(fg.path) or identify(fg.argv0) or identify(script)
    or script:match("/@anthropic%-ai/claude%-code/cli%.js$"),
    "请在 Codex 或 Claude Code 的终端使用。当前前台进程为 " .. (fg.name or "?"))
  return tostring(assert(fg.pid)), fg.cwd
end

local function origin(pane)
  if pane.floating then return pane.label:match("^" .. prefix .. "%-(%d+)%-(.+)$") end
end

rex.action{
  name = "agent_draft_toggle", title = "Toggle Neovim Agent Draft",
  run = function(ctx)
    local all = panes()
    local here = assert(all[ctx.block_id], "请先聚焦 Agent 终端")
    local _, target = origin(here)
    if target then
      assert(rex.session.set_layer_state{ layer_id = here.layer, state = "minimized" })
      if all[target] and all[target].window == here.window then
        assert(rex.session.focus_block{ block_id = target })
      end
      return
    end
    local pid, cwd = agent(here.id)
    local label = prefix .. "-" .. pid .. "-" .. here.id
    for _, p in pairs(all) do
      if p.label == label and p.floating then
        assert(rex.session.set_layer_state{ layer_id = p.layer, state = "normal", focus = true })
        return
      end
    end
    assert(rex.session.new_layer{
      window_id = here.window, bounds = config.bounds, focus = true,
      layout = rex.layout.block{
        flavor = terminal .. ".shell", label = label,
        options = { cwd = cwd, command = launch },
      },
    })
  end,
}
rex.bind(config.toggle, "agent_draft_toggle")

-- Neovim 用 rex do --args - 调用。只接受来自已绑定浮层的请求。
rex.action{
  name = send_action, title = "Send from Neovim Agent Draft",
  args = { text = "string", submit = "boolean", source = "string" },
  run = function(ctx, args)
    assert(ctx.block_id == args.source, "草稿来源不符")
    local all = panes()
    local src = assert(all[args.source], "草稿窗口已不存在")
    local pid, dest = origin(src)
    assert(dest and all[dest] and all[dest].window == src.window, "原 Agent 窗口已关闭或移动")
    local s = args.text:gsub("\r\n", "\n")
    assert(s:find("%S") and not s:find("[%z\1-\8\11-\31\127]"), "提示词为空或包含终端控制字符")
    local desc = assert(rex.session.describe_block{ block_id = dest })
    local native = false
    for key, method in pairs(desc.methods or {}) do
      if key == "input" or method == "input" or (type(method) == "table" and method.name == "input") then
        native = true
      end
    end
    local modes = assert(rex.block.call(terminal, "modes", { block_id = dest }))
    local ready = false
    for _, m in ipairs(modes.modes or {}) do
      if m.name == "bracketed_paste" or m.number == 2004 then ready = m.set end
    end
    assert(ready, "目标未启用括号粘贴，请等 Agent 输入框就绪")
    assert(agent(dest) == pid, "目标进程已更换，请从新的 Agent 重新打开草稿")
    -- 每次只写一次。出现异常不重试，以免重复提交。
    if native then
      local parts = { { paste = s } }
      if args.submit then parts[2] = { key = "enter" } end
      assert(rex.block.call(terminal, "input", { block_id = dest, parts = parts }))
    else
      -- Rex 1.0.1 没有 terminal.input，手动给粘贴内容加边界。
      local bytes = "\27[200~" .. s .. "\27[201~" .. (args.submit and "\r" or "")
      assert(rex.block.call(terminal, "write", { block_id = dest, data = bytes }))
    end
    return { draft_written = true }
  end,
}
