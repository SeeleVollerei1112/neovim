-- Keep Neo-tree usable without loading Eggitor in unrelated projects.
local tree_opts, enabled
local function add_source(opts)
  local defaults = require("neo-tree.defaults")
  local protected = opts.open_files_do_not_replace_types or vim.deepcopy(defaults.open_files_do_not_replace_types)
  if not vim.tbl_contains(protected, "eggitor-console") then table.insert(protected, "eggitor-console") end
  opts.open_files_do_not_replace_types = protected
  opts.sources = opts.sources or vim.deepcopy(defaults.sources)
  if not vim.tbl_contains(opts.sources, "eggitor.sidebar") then table.insert(opts.sources, "eggitor.sidebar") end
  opts.source_selector = opts.source_selector or {}
  local selector = opts.source_selector
  selector.winbar = true
  selector.tabs_layout = selector.tabs_layout or "start"
  selector.sources = selector.sources or vim.deepcopy(defaults.source_selector.sources)
  if not vim.iter(selector.sources):any(function(source) return source.source == "eggitor" end) then
    table.insert(selector.sources, { source = "eggitor", display_name = "Eggitor" })
  end
end

local function project_root(path)
  if not path or path == "" or path:match("^%a[%w+.-]*://") then return end
  local root = vim.fs.root(path, "eggy.json")
  if root and vim.fn.filereadable(root .. "/eggy.json") == 1 then
    return vim.fs.normalize(vim.uv.fs_realpath(root) or root)
  end
end

-- Use the same launcher as PowerShell. Do not race its TCP listener at startup.
local function ensure_launcher(dir, root)
  local script = vim.fn.stdpath("config") .. "/eggitor/project.cjs"
  if vim.fn.has("win32") == 0 or vim.fn.filereadable(script) == 0 then return true end
  local node = vim.fn.exepath("node")
  if node == "" then
    vim.notify("Eggitor 需要 Node.js 22+", vim.log.levels.ERROR)
    return false
  end
  local result = vim.system({ node, script, dir, root, "nvim", tostring(vim.fn.getpid()) },
    { text = true, cwd = dir }):wait(8000)
  if result.code ~= 0 then
    vim.notify("Eggitor: " .. vim.trim(result.stderr or "启动器未响应"), vim.log.levels.ERROR)
    return false
  end
  return true
end

local function register_launcher(dir, root)
  if vim.g.eggitor_local_listener then return true end
  local path = dir .. "/launcher-state.json"
  if vim.fn.filereadable(path) == 0 then return true end
  local ok, state = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(path), "\n")) end)
  if not ok or type(state) ~= "table" or type(state.projects) ~= "table" then return true end
  if type(state.pid) ~= "number" or state.pid <= 0 or not vim.uv.kill(state.pid, 0) then return true end
  for port, project in pairs(state.projects) do
    if type(project) == "table" and type(project.root) == "string" and tonumber(port)
      and type(project.key) == "string" and #project.key == 24 and project.key:match("^%x+$")
      and vim.fs.normalize(project.root):lower() == root:lower() then
      if pcall(vim.fn.serverstart, [[\\.\pipe\eggitor-]] .. project.key) then
        vim.g.eggitor_local_listener = { root = root, port = tonumber(port), editor_port = tonumber(port), pipe = project.key }
        return true
      end
      vim.notify("Eggitor 工程已在其他窗口中监听", vim.log.levels.WARN)
      return false
    end
  end
  return true
end

local function watch_projects(plugin)
  local api = vim.api
  local group = api.nvim_create_augroup("EggitorProject", { clear = true })
  local initial = project_root(vim.fn.argv(0)) or project_root(vim.fn.getcwd())
  local token
  if vim.env.REX_BLOCK and (initial or vim.g.eggitor_local_listener) then
    token, vim.env.OSC7577_TOKEN = vim.env.OSC7577_TOKEN, nil
  end
  -- Each Rex tab owns one Neovim process. Never move its listener to another map.
  local function attach(root)
    if not root then return end
    if not ensure_launcher(plugin.dir, root) or not register_launcher(plugin.dir, root) then return end
    require("lazy").load({ plugins = { plugin.name } })
    local value, err = require("eggitor").panel_port(root)
    local port = tonumber(value)
    if not port or port % 1 ~= 0 or port < 1 or port > 65535 then
      vim.notify(err or "eggy.json 的 serverPort 无效", vim.log.levels.ERROR, { title = "Eggitor" })
      return
    end

    local connection = require("eggitor.connection")
    local session = connection.get(port)
    if session.workspace and session.workspace:lower() ~= root:lower() then
      vim.notify(("Eggitor 端口 %d 已绑定到 %s"):format(port, session.workspace), vim.log.levels.WARN)
      return
    end
    api.nvim_clear_autocmds({ group = group })
    -- Keep the listener alive independently of the sidebar and console.
    local release = connection.subscribe(session, function() end)
    api.nvim_create_autocmd("VimLeavePre", { group = group, once = true, callback = function() release() end })
    connection.start(session, root)

    local listener = vim.g.eggitor_local_listener
    if listener and listener.root == root and listener.pipe and (token or vim.g.eggitor_rex_restore) then
      require("eggitor.resume").setup(listener, token)
    end
  end

  api.nvim_create_autocmd("VimEnter", {
    group = group, once = true,
    callback = function()
      if #api.nvim_list_uis() == 0 then return end
      api.nvim_create_autocmd({ "BufEnter", "BufFilePost" }, {
        group = group,
        callback = function(ev)
          if vim.bo[ev.buf].buftype == "" and vim.bo[ev.buf].buflisted then
            attach(project_root(api.nvim_buf_get_name(ev.buf)))
          end
        end,
      })
      api.nvim_create_autocmd("DirChanged", {
        group = group, callback = function() attach(project_root(vim.fn.getcwd())) end,
      })
      api.nvim_create_autocmd("BufWritePost", {
        group = group, pattern = "eggy.json", callback = function(ev) attach(project_root(ev.file)) end,
      })
      attach(project_root(api.nvim_buf_get_name(0)) or initial or project_root(vim.fn.getcwd()))
    end,
  })
end

return {
  {
    "SeeleVollerei1112/eggitor.nvim",
    build = "npm.cmd ci --ignore-scripts --no-audit --no-fund",
    cmd = "Eggitor",
    init = watch_projects,
    config = function()
      enabled = true
      if tree_opts then
        add_source(tree_opts)
        require("neo-tree").setup(tree_opts)
      end
    end,
  },
  {
    "nvim-neo-tree/neo-tree.nvim",
    optional = true,
    opts = function(_, opts)
      tree_opts = opts
      if enabled then add_source(opts) end
    end,
  },
}
