# Personal AstroNvim v7 configuration

Based on [AstroNvim's official template](https://github.com/AstroNvim/template) and [v7 migration guide](https://docs.astronvim.com/configuration/v7_migration/), with personal preferences migrated from [the old v4 repository](https://github.com/SeeleVollerei1112/neovim/tree/a1d220b7f543e23c083918e5da4a7eba3dcf8214).

## Windows setup

Use Neovim 0.12+, PowerShell 7, Git, a C compiler and the tree-sitter CLI. Back up any existing configuration first. Start with an empty target directory so Lazy cannot load leftover v4 plugins.

```powershell
git clone https://github.com/SeeleVollerei1112/neovim.git "$env:LOCALAPPDATA\nvim"
nvim
```

Let Lazy install plugins. Use `:Lazy restore` for the versions in `lazy-lock.json`, then run `:MasonToolsInstall` and `:checkhealth`. The vim-doge installer needs network access.

## Rex (optional)

After Neovim installs Catppuccin, copy both Lua files from [rex/](rex/) to `%APPDATA%\rex\`. If you already use Rex, merge the settings in `init.lua` and keep `rex-draft-single.lua` alongside it. Run `rex config check` before `rex config reload`.

In a Codex or Claude Code terminal, press **Ctrl+Alt+G** to open or hide a Neovim draft. In normal or visual mode, **Space d p** pastes without submitting and **Space d s** sends the draft or selection with Enter. **Space d x** sends and cuts a selection. Try paste first with an empty prompt.

## Eggitor

Lazy installs [eggitor.nvim](https://github.com/SeeleVollerei1112/eggitor.nvim) using Node.js 22+ and npm. Opening Neo-tree in a regular project leaves Eggitor unloaded. Opening an Eggitor directory or file, or changing into its directory, starts the listener for the first project containing `eggy.json` in that Neovim process. The sidebar and console share that connection. Use `:Eggitor sidebar` or `:Eggitor console` to display them.

Open each map in its own Neovim process, for example in separate Rex tabs. Give each project a distinct `serverPort` in `eggy.json` (the fallback is 9000). Editing a file from another map does not switch the automatic listener. Exit Neovim to release the connection.

Direct connections work without a launcher. To open Rex tabs from the editor and restore launcher-managed maps, follow the plugin's multi-project launcher instructions. The launcher generates `launcher-state.json` in the plugin directory. The Rex trust rule points to `%LOCALAPPDATA%\nvim-data\lazy\eggitor.nvim\resume.vim`.

## Personal preferences preserved

- Space leader, comma localleader, Catppuccin, original spinner glyphs, original ASCII dashboard moved from Alpha to Snacks.
- Relative/absolute line numbers, wrap enabled, signcolumn auto, no spell check, 500 KiB / 10,000 line large-file thresholds, autopairs/completion enabled, URL highlights, notifications initially off (set `features.notifications = true` in `astrocore.lua` if desired).
- H/L buffer navigation, Space b D pick-to-close, Space l g lazygit alias, gl diagnostic float; formatting on save (1000 ms), inlay hints, CodeLens, semantic tokens, reference highlighting via Snacks.words.
- Original WSL clipboard commands, now guarded by WSL detection and executable checks; other platforms use the normal provider.
- Rainbow delimiters, Surround, Dropbar and statusline clock remain community integrations. Dropbar takes over the winbar; the Heirline statusline is retained.

## Selected migrations and keymaps

| Old | New | Keys / notes |
|---|---|---|
| better-escape | native map | jk/kj in insert mode; subject to timeoutlen |
| markdown-preview | render-markdown | Space M t; Markdown rendered in the editor, not a browser |
| noice | native UI2 + default Snacks | UI2 experimental; opt out with `vim.g.personal_ui2 = false` at top of init.lua |
| Quickfix and location lists | Trouble + Snacks | Space x q / x l toggle Trouble lists; Space x D / x d populate them from diagnostics and open Trouble; Space x x toggles diagnostics; Space x Q / x L search lists with Snacks |
| lsplinks | native gx | documentLink when supported by server |
| lsp-lens | native CodeLens | requires server support; not a full equivalent of reference-count lens |
| actions-preview | native code actions / Snacks UI select | gra / Space l a; no dedicated diff preview |
| mini-indentscope | Snacks indent | Space u pipe toggles guides |
| marks | native Marks + Snacks | ma, 'a, `a, Space f ' |
| vim-easy-align | mini.align | ga / gA |
| neogen | vim-doge | Space c D; Alt+n/p placeholders; LDoc for Lua |
| vim-move | native :move | Alt+j/k in normal and visual mode, counts and boundaries; visual ranges moved as lines |
| Leap | Flash | s forward; S backward in normal/operator mode; visual Space S backward; gs across windows. Type a search term, then press the label at the target. / and ? also show labels. |
| EasyMotion keys | Flash labels | Space Space j/k jump to a line below/above; w/b jump to a word start forward/backward; e/ge jump to a word end forward/backward. Pick these targets with two-letter labels. Space Space s searches literal text and Space Space / takes a Vim regex. Both show single-letter labels before and after the cursor in the current window as you type. Space Space * labels matches for the whole word under the cursor in the current window. |

The AstroCommunity Lua pack is enabled. The Mason installer explicitly requests LuaLS. Other parser dependencies used by the editor are retained; automatic parser installation for every new filetype is off. Future language tools may be installed explicitly. StyLua is optional (LuaLS formatting works without it); enabling StyLua should be paired with the corresponding formatting-source setup. Copilot and DAP virtual text are optional commented imports. Presence, test adapters, nvim-lint, old Java/clangd configuration, redundant signature and JS/LaTeX example overrides are not loaded. AstroNvim's default plugins are not otherwise stripped. Lazy.nvim remains the package manager, as required by AstroNvim's LazySpec architecture.

## Sources

- https://docs.astronvim.com/configuration/v7_migration/
- https://docs.astronvim.com/configuration/customizing_plugins/
- https://github.com/AstroNvim/template
- https://github.com/AstroNvim/AstroNvim/tree/v7.0.0
- https://github.com/AstroNvim/astrocommunity
- https://github.com/folke/flash.nvim
- https://github.com/folke/trouble.nvim
- https://github.com/kkoomen/vim-doge
- https://neovim.io/doc/user/news-0.12/
