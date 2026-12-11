# nvim-config

My personal Neovim configuration, using [lazy.nvim](https://github.com/folke/lazy.nvim) as the
plugin manager. Works on macOS and Windows — the few OS-specific bits are gated behind
`vim.fn.has("win32")` checks.

Requires **Neovim 0.12+**. The `main` branch of nvim-treesitter requires 0.12 or later, and
refuses to run below it — check with `nvim --version` before cloning. Developed on 0.13.

## What's included

- **Colorscheme:** [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) (storm style)
- **Statusline:** [lualine.nvim](https://github.com/nvim-lualine/lualine.nvim)
- **File explorer:** [nvim-tree.lua](https://github.com/nvim-tree/nvim-tree.lua) (`<leader>e` / `<C-b>`)
- **Fuzzy finder:** [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) (`<leader>ff/fg/fb/fh`)
- **Syntax/indent:** [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) (`main` branch)
- **LSP:** [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) +
  [mason.nvim](https://github.com/williamboman/mason.nvim) +
  [mason-lspconfig.nvim](https://github.com/williamboman/mason-lspconfig.nvim)
  (`cssls`, `gopls`, `html`, `jsonls`, `lua_ls`, `pyright`, `ts_ls`)
- **Completion:** [nvim-cmp](https://github.com/hrsh7th/nvim-cmp) + `nvim-autopairs`
- **Formatting on save:** [conform.nvim](https://github.com/stevearc/conform.nvim)
  (prettier/prettierd, black, stylua, goimports/gofumpt)
- **Git:** [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) (hunks, blame) +
  [diffview.nvim](https://github.com/sindrets/diffview.nvim)
- **Debugging:** [nvim-dap](https://github.com/mfussenegger/nvim-dap) + dap-ui + nvim-dap-go
- **Commenting:** built-in Neovim `gc` / `gcc` (no plugin needed on Neovim 0.10+)
- **Markdown rendering:** [render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim)
  — in-buffer headings, tables, code blocks (`<leader>mr` to toggle)
- **Mermaid viewer:** local module, renders diagrams in the browser with zoom/pan
  (`<leader>md` / `<leader>mb`) — see [Mermaid diagrams](#mermaid-diagrams)
- **which-key.nvim** for keymap hints

## Requirements

### Both platforms

| Tool | Why | Required? |
|---|---|---|
| **Neovim 0.12+** | the editor; treesitter `main` requires it | yes |
| **git** | lazy.nvim clones plugins over git | yes |
| **`tree-sitter` CLI** | **builds every treesitter parser** — without it, syntax highlighting silently does not work | **yes** |
| **C compiler** | the `tree-sitter` CLI invokes it to compile each parser | yes |
| **Nerd Font** | icons in lualine, nvim-tree, telescope, render-markdown | strongly recommended |
| **ripgrep** (`rg`) | Telescope live-grep | yes |
| **fd** | faster file finding for Telescope | recommended |
| **node** | `pyright`, `ts_ls`, `cssls`, `jsonls`, `html`, prettier/prettierd | yes |
| **go** | `gopls`, `goimports`, `gofumpt` | if you write Go |
| **python** | `pyright`, `black` | if you write Python |
| **stylua** | Lua formatter used by conform.nvim | recommended |

> **The `tree-sitter` CLI is the one that bites.** This config pins nvim-treesitter to its
> `main` branch, which builds parsers by shelling out to `tree-sitter generate` and
> `tree-sitter build`. The old `master`-branch options (`ensure_installed`, `auto_install`,
> `highlight.enable`, `install.compilers`) **do not exist on `main` and are silently ignored** —
> so a config written in that style appears fine while installing zero parsers. If the CLI is
> missing, this config prints a warning at startup.

Markdown still highlights without any of this, because Neovim bundles the `markdown` and
`markdown_inline` parsers itself. Everything else does not.

### macOS

```bash
brew install neovim git ripgrep fd node go python stylua tree-sitter-cli
brew install --cask font-jetbrains-mono-nerd-font
xcode-select --install   # provides clang, the C compiler
```

Then set your terminal's font to JetBrainsMono Nerd Font.

### Windows

```powershell
winget install Neovim.Neovim Git.Git BurntSushi.ripgrep.MSVC sharkdp.fd OpenJS.NodeJS GoLang.Go Python.Python.3
winget install LLVM.LLVM          # provides clang, the C compiler
npm install -g tree-sitter-cli
```

Install a Nerd Font (e.g. [JetBrainsMono](https://github.com/ryanoasis/nerd-fonts/releases))
and select it in Windows Terminal.

`init.lua` prepends these to `PATH` on Windows and points `CC` at clang, so adjust the paths
there if yours differ:

```
C:/Users/starw/AppData/Local/nvim-tools
C:/nvm4w/nodejs
C:/Program Files/LLVM/bin
CC = C:/Program Files/LLVM/bin/clang.exe
```

`options.lua` also switches the shell to Git Bash when
`C:/Program Files/Git/bin/bash.exe` exists.

## Fresh setup from scratch

1. **Install the prerequisites** for your platform, above. Do this first — Neovim will not
   build parsers without the `tree-sitter` CLI and a compiler.

2. **Verify the two that matter:**

   ```bash
   tree-sitter --version
   nvim --version
   ```

3. **Back up any existing config**, if you have one:

   ```bash
   mv ~/.config/nvim ~/.config/nvim.bak
   ```

   On Windows the config lives at `%LOCALAPPDATA%\nvim`.

4. **Clone:**

   ```bash
   git clone https://github.com/sambeetpanda507/nvim-config.git ~/.config/nvim
   ```

   On Windows:

   ```powershell
   git clone https://github.com/sambeetpanda507/nvim-config.git $env:LOCALAPPDATA\nvim
   ```

5. **Launch `nvim`.** lazy.nvim bootstraps itself and installs every plugin pinned in
   `lazy-lock.json`. Treesitter then compiles the 22 parsers in the background — this takes a
   couple of minutes on a cold start. Mason installs the LSP servers via `ensure_installed`.

6. **Quit and relaunch** once installation settles.

7. **Check your work:**

   ```vim
   :checkhealth nvim-treesitter
   :Lazy
   :Mason
   ```

   `:checkhealth nvim-treesitter` is the one to read — it reports the CLI version and every
   installed parser.

### If highlighting does not work

Almost always the `tree-sitter` CLI. Confirm `tree-sitter --version` works **in the same
shell Neovim runs commands from** (on Windows that is Git Bash, per `options.lua`), then
force a rebuild:

```vim
:TSUpdate
:TSInstall typescript tsx go lua
```

Parsers land in `stdpath("data")/site/parser`.

## Mermaid diagrams

`render-markdown.nvim` styles markdown inside the buffer, but it does not render mermaid, and
no terminal-based plugin can: mermaid needs a real layout engine and an image surface.
`lua/config/mermaid.lua` therefore extracts ` ```mermaid ` blocks and renders them in your
browser.

| Key | Command | Does |
|---|---|---|
| `<leader>md` | `:MermaidPreview` | every diagram in the buffer |
| `<leader>mb` | `:MermaidPreviewBlock` | only the one under the cursor |
| — | `:MermaidVendor` | refresh the vendored mermaid bundle (see below) |

Each diagram gets zoom in/out, Fit, and a button to open it full screen in a new tab. Scroll
to zoom at the pointer, drag to pan, double-click to fit.

**No server and no network.** It writes plain files into `stdpath("data")/mermaid-viewer/`
and opens one with the system handler. Nothing listens on a port, nothing is fetched at
render time. It is a snapshot — re-run the keymap after editing.

`vendor/mermaid.min.js` is committed deliberately:

```
mermaid@12.4.1 dist/mermaid.min.js
sha256 9b5293fd4b93ee841010d1089147c585d2a29a7f9605070d2a0d8d3c32f90820
```

so that every machine renders with the same audited file and nothing is downloaded at
runtime. It is copied into the data directory whenever it differs from the cached copy, so a
`git pull` that bumps it takes effect. To bump the version, edit the pinned URL in
`lua/config/mermaid.lua`, run `:MermaidVendor`, and commit the result.

Diagrams render with mermaid's `antiscript` security level: inline HTML such as `<br/>` works,
but `<script>` is stripped, since the viewer renders whatever buffer is open.

Mermaid 12 specifically, because its flowchart layout matches what GitHub renders. Version 11
laid dense flowcharts with subgraphs out roughly twice as wide, which is why diagrams here can
look different from the same file on GitHub if the bundle is downgraded.

## Keymaps

Leader is `<Space>`.

| Key | Action |
|---|---|
| `jj` (insert mode) | Exit to normal mode |
| `<leader>w` | Save file |
| `<leader>q` | Quit window |
| `<leader>ff` / `fg` / `fb` / `fh` | Telescope: find files / live grep / buffers / help |
| `<leader>e` or `<C-b>` | Toggle file explorer |
| `<leader>fm` | Format file |
| `<Esc>` | Clear search highlight |
| `<leader>dd` | Show line diagnostics |
| `]d` / `[d` | Next/previous diagnostic |
| `<leader>dl` | Diagnostics to location list |
| `]h` / `[h` | Next/previous git hunk |
| `<leader>hp/hs/hr/hb/hd` | Preview/stage/reset hunk, blame line, diff file |
| `<leader>gd/gc/gh` | Open/close diffview, file git history |
| `gd` / `gr` / `K` / `<leader>rn` / `<leader>ca` | LSP: definition / references / hover / rename / code action |
| `<leader>db/dc/di/do/du` | DAP: toggle breakpoint, continue, step into/over, toggle UI |
| `gc` (visual) / `gcc` (normal) | Toggle comment (built-in) |
| `<leader>mr` | Toggle in-buffer markdown rendering *(markdown only)* |
| `<leader>md` | Mermaid: all diagrams in the buffer *(markdown only)* |
| `<leader>mb` | Mermaid: diagram under the cursor *(markdown only)* |

## Layout

```
init.lua                  entry point; Windows PATH/CC overrides
lua/config/options.lua    options, markdown buffer settings, Windows shell
lua/config/keymaps.lua    global keymaps
lua/config/lazy.lua       lazy.nvim bootstrap
lua/config/mermaid.lua    mermaid viewer
lua/plugins/init.lua      every plugin spec
vendor/mermaid.min.js     pinned mermaid bundle (see above)
lazy-lock.json            pinned plugin commits
```
