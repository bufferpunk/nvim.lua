# Neovim Config (LazyVim)

Personal Neovim configuration based on [LazyVim](https://lazyvim.github.io/). It bootstraps `lazy.nvim` via `lua/config/lazy.lua` and adds custom options, autocmds, and plugin specs.

## Features

- **LazyVim extras** (`lazyvim.json`): Copilot + Copilot Chat, LuaSnip, mini.hipatterns, and language packs for TypeScript, Dart, Go, Java, JSON, Markdown, Prisma, Python, Rust, SQL, Svelte, TOML, Vue, YAML.
- **Completion** (`lua/plugins/blink-cmp.lua`): `blink.cmp` with LSP, path, LuaSnip (`;` trigger), buffer, dadbod, emoji, and dictionary sources.
- **Copilot** (`lua/plugins/copilot.lua`): inline ghost-text suggestions and Copilot NES (`<Tab>` accept in normal mode, `<C-l>` in insert mode), plus chat keymaps `<leader>aa` (toggle), `<leader>ae` (explain selection), `<leader>af` (fix selection).
- **UI** (`lua/plugins/ui.lua`): slanted bufferline separators, rounded lualine separators.
- **Python venvs** (`lua/plugins/venv.lua`): `,v` opens `venv-selector` using `fd` to discover venvs under `~`.
- **Dart** (`lua/plugins/dartls.lua`): enables `dartls`.
- **Behavior** (`lua/config/`): system clipboard, truecolor, `.vue` filetype, transparent background highlights, autosave on `InsertLeave`/`TextChanged`.

## Dependencies

`install.sh` installs all of the following automatically for `apt`, `dnf`, `pacman`, or `brew`:

| Dependency | Used for |
| --- | --- |
| Neovim >= 0.11 (latest stable tarball if missing/old) | Editor (`vim.lsp.enable`, `vim.uv`) |
| `git`, `curl`, `ca-certificates`, `tar`, `gzip`, `xz`, `unzip` | lazy.nvim bootstrap and plugin builds |
| C/C++ build toolchain (`gcc`, `g++`, `make`, `pkg-config`) | Treesitter parsers and native plugin builds |
| `ripgrep`, `fd` (`fd-find`), `fzf` | Searching, snacks pickers, `venv-selector`, blink dictionary |
| `nodejs`, `npm`, `tree-sitter-cli` | JS/TS LSPs, formatters, Treesitter parser installation |
| `python3`, `python3-pip`, `python3-venv` | Python provider, linting/formatting, virtualenvs |
| `go`, `rust`/`cargo`, JDK, Dart SDK | Language servers/tools for enabled extras |
| `sqlite3`, `libsqlite3-dev`, `luarocks`, `jq`, `tree` | Editor tooling/plugins |
| `xclip`, `xsel`, `wl-clipboard` | System clipboard (`unnamedplus`) |
| `wordnet` (`wn`), `imagemagick`, `ghostscript` | Dictionary definitions and preview features |
| `lazygit` | Git UI |
| JetBrainsMono Nerd Font | Icons in the UI |

> macOS (`brew`) support installs Homebrew equivalents; a Nerd Font is installed to `~/.local/share/fonts/JetBrainsMonoNerdFont` on all platforms and must be selected in your terminal.

## Install

Back up any existing config first:

```bash
mv ~/.config/nvim ~/.config/nvim.bak
mv ~/.local/share/nvim ~/.local/share/nvim.bak
mv ~/.local/state/nvim ~/.local/state/nvim.bak
mv ~/.cache/nvim ~/.cache/nvim.bak
```

Clone this repo to `~/.config/nvim` and run the install script:

```bash
git clone https://github.com/bufferpunk/nvim.lua ~/.config/nvim
cd ~/.config/nvim
./install.sh
```

The script performs a full install in order:

1. System packages via the detected package manager (plus `fd` symlink on Debian/Ubuntu).
2. Latest stable Neovim, `lazygit`, `tree-sitter-cli`, JetBrainsMono Nerd Font, and Dart SDK when missing.
3. Headless `Lazy! sync` (installs all plugins declared in `lazy-lock.json` and `lazyvim.json`).
4. Headless `MasonInstall` for every LSP, formatter, and linter required by the enabled LazyVim extras and `ensure_installed` lists.
5. Headless Treesitter `install` for all `ensure_installed` parsers.

Options:

```bash
./install.sh --no-sync     # system deps only; skip plugin/Mason/Treesitter sync
./install.sh --skip-font   # do not install the Nerd Font
./install.sh --skip-dart   # do not install the Dart SDK
./install.sh --help
```

After running, select the Nerd Font in your terminal and start Neovim:

```bash
nvim
```

## Post-install

- `:checkhealth` — verify providers and external tools.
- `:Copilot auth` — sign in to GitHub Copilot.
- `:Mason` — manage LSPs/formatters/linters.
- `,v` in a Python file — choose a virtualenv.
- Dictionary source reads `~/github/dotfiles-latest/dictionaries` (created by the script) and `~/.config/nvim/lua/dicts/en.utf-8.add`.

## Updating

```bash
cd ~/.config/nvim
git pull
./install.sh
```

## Notes

- `lua/plugins/example.lua` is a disabled LazyVim example spec.
- The `ColorScheme` autocmd in `lua/config/options.lua` forces transparent backgrounds; remove it if you prefer opaque ones.
- Autosave runs for listed, named buffers on `InsertLeave`/`TextChanged` (`lua/config/autocmds.lua`).

## License

See [LICENSE](./LICENSE).
