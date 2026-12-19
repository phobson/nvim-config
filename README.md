# Neovim configuration

Shared configuration for native Windows and Linux/WSL, using lazy.nvim,
Telescope, nvim-tree, Blink completion, Conform formatting, and Neovim's native LSP support.
Use Neovim 0.12.x; the Windows setup was tested with 0.12.6.

## Requirements

Install these separately for each OS where Neovim runs:

- **Git** to bootstrap lazy.nvim and install plugins.
- **Node.js LTS with npm**, available on PATH. Mason needs npm for the JSON
  and YAML language servers and, unless supplied externally, Prettier.
  Copilot also needs Node.js.
- **ripgrep** (`rg`) for Telescope file discovery and content search.
- **uv** for the Python runner mappings and the recommended ty installation.
  A uv-managed Python is sufficient; a global Python installation is not
  required when ty is already installed through uv.
- **Native build tools** for Telescope's fzf sorter: CMake and Microsoft C++
  Build Tools on Windows; make and a C compiler on WSL/Linux.
- A **Nerd Font** configured in the terminal for the enabled icons.

Standalone `fzf`/`fzf.exe` is **not required** by this configuration.
`telescope-fzf-native.nvim` builds a library that Telescope loads directly.
Search still uses `rg`. Without the compiled library, Telescope warns and
falls back to its built-in sorter.

## Windows setup

Place this repository at `$env:LOCALAPPDATA\nvim`, normally
`C:\Users\<user>\AppData\Local\nvim`.

With [Scoop](https://scoop.sh/) already installed, install the user-level tools:

```powershell
scoop install neovim git nodejs-lts cmake uv ripgrep
uv python install 3.13
uv tool install ty
uv tool update-shell
```

Install Microsoft's C++ compiler and Windows SDK. This can require elevation
and a substantial download:

```powershell
winget install --id Microsoft.VisualStudio.2022.BuildTools --exact --source winget --accept-package-agreements --accept-source-agreements --override '--wait --passive --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'
```

If you already use Pixi, `rg` and Prettier can instead be supplied through it:

```powershell
pixi global install ripgrep
pixi global install prettier
```

Do not install the same tool through multiple managers unnecessarily.
Prettier is optional at this step because Mason can install it once npm works.
Installing Prettier alone does not replace the Node/npm requirement for the
language servers.

Restart the terminal after installation so Neovim inherits the updated PATH.
In particular, the Windows Store `python.exe` alias is not a usable Python
installation for Mason.

## WSL/Linux setup

Place this repository at `~/.config/nvim`, or `$XDG_CONFIG_HOME/nvim` if set.
Install Neovim 0.12.x and a supported Node.js LTS release with npm using your
preferred package manager. Windows installations do not substitute for native
Linux executables.

On Debian/Ubuntu, install the remaining build/search prerequisites:

```sh
sudo apt update
sudo apt install git build-essential ripgrep curl unzip
```

Install [uv](https://docs.astral.sh/uv/getting-started/installation/) if needed,
then provision Python and ty:

```sh
uv python install 3.13
uv tool install ty
uv tool update-shell
```

Restart the shell after updating PATH. Existing Mason-managed ty installations
also remain usable. If you choose Mason to install ty rather than uv, it needs
a working `python` or `python3` with pip available.

## First launch and tool ownership

Launch `nvim .` and let lazy.nvim install the plugins. Mason adds its own
executables to Neovim's PATH, and **mason-tool-installer is the only automatic
Mason installation coordinator**.

The tool list is in `lua/config/tools.lua`: Lua LS, Ruff, ty, JSON LS, YAML LS,
clangd, rust-analyzer, StyLua, Prettier, and shfmt. An executable already
available to Neovim satisfies its requirement; for example, Pixi Prettier and uv ty are not reinstalled by
Mason. Existing Mason executables can take precedence over external tools.
Missing installer prerequisites produce an actionable warning rather than
competing installation attempts.

After changing PATH or installing prerequisites, restart Neovim. Useful commands:

- `:Mason` — inspect installed tools.
- `:MasonLog` — inspect installation failures.
- `:MasonToolsInstallSync` — install missing managed tools and wait for completion.
- `:Lazy build telescope-fzf-native.nvim` — rebuild the native sorter.
- `:checkhealth vim.lsp` — inspect language-server configuration and attachments.
- `:lua print(vim.fn.exepath("npm"))` — verify Neovim's executable discovery.
- `:lua require("telescope").load_extension("fzf")` — verify the native extension loads.

The native build uses CMake on Windows and make on WSL/Linux. Windows produces
`build/libfzf.dll` in the installed plugin directory. Do not copy that DLL into
WSL; rebuild the platform-specific library there.

Keep `lazy-lock.json` under version control. Use `:Lazy restore` when you want
installed plugins to match its pinned revisions.

## Editing and Python workflows

The leader key is Space:

- `<leader>ff` / `<leader>fg` — Telescope find-files / live-grep.
- `<leader>tt` — toggle nvim-tree.
- `<leader>lf` — format with Prettier for JSON/JSONC, YAML, and Markdown;
  shfmt for shell; Ruff for Python; and an available LSP formatter otherwise.
  Lua uses StyLua. Formatter selection is in `lua/plugins/formatting.lua`.
  Formatting is manual, not automatically enabled on save.
- `<leader>py` — save and run the current file with `uv run` in a terminal split.
- `<leader>ipy` — save and run it with `uv run ipython -i` in a terminal split.
  IPython must be available in the project's uv environment; for example,
  add it with `uv add --dev ipython` in that project.
- `<Alt-l>` — accept a Copilot suggestion after authenticating with `:Copilot setup`.

Python commands pass the filename as a separate argument, including when the
path contains spaces. uv uses Neovim's current working directory for project
discovery, so start Neovim in the intended project root.

Shared file exclusions live in `lua/config/file_filters.lua` and apply to both
the file tree and Telescope. Search includes hidden and git-ignored files
except for those explicit exclusions.

Colorrex follows the Rex/Ghostty terminal palette, including the lualine theme.
No alternative theme or debugger plugins are configured. Previously installed
unused plugins may remain on disk until explicitly cleaned through Lazy.

### Language intelligence

ty provides Python type checking, API completion, navigation, and hover help;
Ruff provides linting, code actions, and formatting. Blink displays completion
results and signature help. `<leader>th` toggles inlay hints for the current
buffer when supported by its server. Ruff formatting does not also organize
imports or apply lint fixes; use code actions for those operations.

For library-aware Python completion, install the project's dependencies in its
environment (`uv sync` for a uv project). ty discovers active virtual environments,
Conda/Pixi environments, and project `.venv` directories. Start Neovim from the
intended environment when using Conda/Pixi. Keep project-specific Ruff rules and
ty settings in `pyproject.toml`, `ruff.toml`, or `ty.toml`, not this editor config.

JSON and YAML use SchemaStore catalogs for schema-aware completion and validation.
Custom formats may still need an explicit schema association.

C uses clangd; accurate project navigation/completion may require a
`compile_commands.json` generated by your build system. Rust uses rust-analyzer.
With rustup, install the actual language server component with
`rustup component add rust-analyzer`; the rustup proxy alone is not sufficient.
Mason supplies rust-analyzer only when no executable is already discoverable.
Rust development and integration tests also need a working Rust/Cargo toolchain.

Syntax highlighting currently uses Neovim's bundled support; installing additional
Tree-sitter parsers is optional and is not managed by this configuration.

Use `:ConformInfo` to inspect formatting tools. `<leader>lf` remains manual; no
format-on-save is configured.

## Validation

Run these from the configuration directory on either platform:

```sh
nvim --headless -u NONE -l tests/smoke.lua
nvim --headless -i NONE -S tests/integration.lua
```

The first suite tests Lua syntax, path filters, tool installation conditions,
Conform selection, LSP capabilities/settings, command arguments, and both
platform build branches without installing plugins.

The integration suite uses the normal configuration and installed tools. It
creates and removes a temporary project, testing actual language-server
attachment (including C/Rust), Python diagnostics/navigation, completion requests,
schema catalogs, formatting (including StyLua),
Telescope pickers/native sorting, file-tree operations, and Python terminal
execution with spaces in the path. It may populate uv's cache or download a
Python runtime if none is suitable. It does not verify authenticated Copilot
suggestions or a full interactive IPython session.

The updated suites have passed on WSL/Linux. Native Windows execution of this
revision still needs verification; the smoke suite covers both build branches.
