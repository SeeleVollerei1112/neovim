// Short-lived entry point for both shells and Neovim. The lifetime check is
// preloaded into launcher.cjs itself, so there is no resident watcher process.
const fs = require('node:fs');
const path = require('node:path');
const { spawn } = require('node:child_process');
const { setTimeout: sleep } = require('node:timers/promises');
const cli = require.main === module;
const plugin = cli ? process.argv[2] : path.dirname(process.argv[1]);
const launcher = path.join(plugin, 'launcher.cjs');
const state = path.join(plugin, 'launcher-state.json');
const cache = path.resolve(plugin, '../../eggitor/launcher');
const lock = path.join(cache, 'startup.lock');
const owners = path.join(cache, 'owners.json');
const registry = path.join(cache, 'projects.json');
const editorRegistry = process.env.EGGITOR_VSCODE_PROJECTS ||
  'D:/FeverApps/party_pc/Documents/vscode_projs.json';

function read(file) {
  try { return JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '')); }
  catch { return null; }
}
function alive(pid) {
  if (!Number.isSafeInteger(pid) || pid < 1) return false;
  try { process.kill(pid, 0); return true; } catch { return false; }
}
function write(file, value) {
  const tmp = file + '.' + process.pid + '.tmp';
  fs.writeFileSync(tmp, JSON.stringify(value));
  fs.renameSync(tmp, file);
}
function hasEditor(projects) {
  return Object.values(projects || {}).some(p => /^[a-f0-9]{24}$/i.test(p?.key) &&
    fs.existsSync('\\\\.\\pipe\\eggitor-' + p.key));
}

// launcher.cjs accepts one parent directory and one project list. Include
// explicitly entered roots outside that directory without editing the game's list.
function updateRegistry(entries) {
  const projects = Object.assign(Object.create(null), read(editorRegistry));
  for (const entry of entries) projects[entry.id] = { lua_root: entry.root };
  const previous = read(registry);
  if (JSON.stringify(previous) !== JSON.stringify(projects)) write(registry, projects);
}

async function enter() {
  const root = fs.realpathSync.native(process.argv[3]);
  const kind = process.argv[4];
  const pid = Number(process.argv[5]);
  const config = read(path.join(root, 'eggy.json'));
  const port = Number(config?.serverPort);
  if (!config || !Number.isInteger(port) || port < 1 || port > 65535)
    throw Error('eggy.json 缺少有效的 serverPort');
  if (!['shell', 'nvim'].includes(kind) || !alive(pid)) throw Error('无效的调用进程');
  if (!fs.existsSync(launcher)) throw Error('请先用 Lazy 安装 eggitor.nvim');
  fs.mkdirSync(cache, { recursive: true });
  // Serialize a terminal and Neovim starting in the same directory at once.
  const deadline = Date.now() + 4000;
  while (true) {
    try { fs.mkdirSync(lock); break; }
    catch (e) {
      if (e.code !== 'EEXIST' || Date.now() > deadline) throw e;
      const stat = fs.statSync(lock, { throwIfNoEntry: false });
      if (stat && Date.now() - stat.mtimeMs > 10000) {
        try { fs.rmdirSync(lock); } catch {}
      }
      await sleep(60);
    }
  }
  try {
    const current = read(state);
    const running = current?.pid !== process.pid && alive(current?.pid);
    const previous = read(owners);
    const tracked = running && previous?.launcher === current.pid;
    // Leave launchers started outside this configuration alone.
    if (running && !tracked) return;
    const entries = tracked ? previous.entries.filter(e => alive(e.pid) && e.pid !== pid) : [];
    entries.push({ kind, pid, root, id: String(config.projectID ?? '') });
    updateRegistry(entries);
    let id = current?.pid;
    if (!running) {
      const env = { ...process.env };
      delete env.OSC7577_TOKEN;
      delete env.REX_BLOCK;
      const child = spawn(process.execPath, ['--require', __filename, launcher, '--projects',
        path.dirname(root), 'nvim.exe', registry], {
        cwd: plugin, detached: true, windowsHide: true, stdio: 'ignore', env,
      });
      child.unref();
      id = child.pid;
    }
    write(owners, { launcher: id, entries });
    for (let i = 0; i < 65; i++) {
      const data = read(state);
      if (data?.pid === id && Object.hasOwn(data.projects, port)) {
        const entry = data.projects[port];
        if (!entry || entry.root.toLowerCase() !== root.toLowerCase())
          throw Error('工程端口冲突 ' + port + '，请检查 eggy.json');
        return;
      }
      if (!alive(id)) break;
      await sleep(40);
    }
    throw Error('启动器未登记当前工程');
  } finally { fs.rmdirSync(lock); }
}

if (cli) {
  enter().catch(e => { console.error(e.message); process.exitCode = 1; });
} else {
  let seenEditor = false;
  let idle = 0;
  let stamp;
  setInterval(() => {
    if (fs.existsSync(lock)) { idle = 0; return; }
    const data = read(owners);
    const active = read(state);
    if (data?.launcher !== process.pid || active?.pid !== process.pid) return;
    const live = data.entries.filter(e => alive(e.pid));
    const editing = live.some(e => e.kind === 'nvim') || hasEditor(active.projects);
    seenEditor ||= editing || data.entries.some(e => e.kind === 'nvim');
    // A shell may wait for the first map. After that, only map editors count.
    idle = editing || (!seenEditor && live.length) ? 0 : idle + 1;
    if (idle >= 3) {
      try { fs.mkdirSync(lock); } catch { idle = 0; return; }
      // Retire only our own generated runtime files. A recycled PID must not
      // make a later invocation mistake a different process for this launcher.
      try {
        if (read(state)?.pid !== process.pid || read(owners)?.launcher !== process.pid) return;
        for (const file of [registry, owners, state]) {
          try { fs.unlinkSync(file); } catch {}
        }
      } finally { fs.rmdirSync(lock); }
      process.exit(0);
    }
    const next = fs.statSync(editorRegistry, { throwIfNoEntry: false })?.mtimeMs;
    if (stamp !== next) {
      try { updateRegistry(data.entries); stamp = next; } catch {}
    }
  }, 500).unref();
}
