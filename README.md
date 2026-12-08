# nvim-config

My personal Neovim configuration, using [lazy.nvim](https://github.com/folke/lazy.nvim) as the
plugin manager. Works on Windows and macOS — the few OS-specific bits are gated behind
`vim.fn.has("win32")` checks.

## What's included

- **Colorscheme:** [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) (storm style)
- **Statusline:** [lualine.nvim](https://github.com/nvim-lualine/lualine.nvim)
- **File explorer:** [nvim-tree.lua](https://github.com/nvim-tree/nvim-tree.lua) (`<leader>e` / `<C-b>`)
- **Fuzzy finder:** [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) (`<leader>ff/fg/fb/fh`)
- **Syntax/indent:** [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter)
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
- **Markdown preview:** [markdown-preview.nvim](https://github.com/iamcco/markdown-preview.nvim)
  (`<leader>mp`)
- **which-key.nvim** for keymap hints

## Prerequisites (macOS)

Install [Homebrew](https://brew.sh) first if you don't have it, then:

```bash
brew install neovim git ripgrep fd node go python stylua
brew install --cask font-jetbrains-mono-nerd-font
```

What each one is for:

| Tool | Why |
|---|---|
| `neovim` | the editor itself (0.10+ required for built-in `gc` commenting; this config is tested on 0.12) |
| `git` | plugin manager clones plugins via git |
| `ripgrep` (`rg`) | used by Telescope live-grep and `:grep` |
| `fd` | faster file finding for Telescope |
| `node` | required by `pyright`, `ts_ls`, `cssls`, `jsonls`, `html`, prettier/prettierd, markdown-preview |
| `go` | needed to build `gopls`, `goimports`, `gofumpt` (Mason installs the LSP/tool binaries themselves, but `go` must be on PATH for some) |
| `python` | needed for `pyright` and the `black` formatter (`pip install black` or let Mason manage it) |
| `stylua` | Lua formatter used by conform.nvim |
| Nerd Font | icons in lualine, nvim-tree, telescope — set your terminal's font to it |

Xcode Command Line Tools (`xcode-select --install`) give you `clang`, which is all the C compiler
nvim-treesitter needs on macOS — unlike Windows, no `zig`/LLVM workaround is required.

## Install

```bash
git clone <this-repo-url> ~/.config/nvim
nvim
```

On first launch, `lazy.nvim` bootstraps itself and installs every plugin pinned in
`lazy-lock.json`. Then run `:Mason` and install `cssls`, `gopls`, `html`, `jsonls`, `lua_ls`,
`pyright`, `ts_ls` if `mason-lspconfig` doesn't pull them automatically (it should, via
`ensure_installed`).

Restart Neovim once everything finishes installing.

## Key differences from the Windows setup

- `init.lua` only sets `PATH`/`CC` overrides (pointing at a local LLVM/clang and a node install)
  when `vim.fn.has("win32")` is true — on macOS these are skipped since Xcode's `clang` and your
  Homebrew `node` are already on `PATH`.
- `options.lua` only forces the shell to Git Bash's `bash.exe` on Windows; macOS keeps your
  default `$SHELL`.
- `nvim-treesitter` only forces the `zig` compiler on Windows; macOS uses `clang` from Xcode CLT.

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
