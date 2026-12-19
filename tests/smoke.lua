-- Run from the config directory: nvim --headless -u NONE -l tests/smoke.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())

local function equal(actual, expected)
    assert(vim.deep_equal(actual, expected), vim.inspect({ actual = actual, expected = expected }))
end

for _, case in ipairs({
    { output = "ssh.exe\n", code = 0, expected = "ssh.exe" },
    { output = "ssh -i /custom/key\n", code = 0, expected = "ssh -i /custom/key" },
    { output = "", code = 1 },
    { output = "\n", code = 0 },
    { output = "git unavailable", code = 127 },
    { command = "custom-ssh", expected = "custom-ssh" },
}) do
    local env = { GIT_SSH_COMMAND = case.command }
    local config = assert(loadfile("lua/config/lazy.lua"))
    setfenv(config, {
        vim = {
            env = env,
            trim = vim.trim,
            v = { shell_error = case.code },
            fn = {
                system = function(args)
                    assert(not case.command, "Existing SSH override must skip Git lookup")
                    equal(args, { "git", "config", "--get", "core.sshCommand" })
                    return case.output
                end,
                stdpath = function()
                    equal(env.GIT_SSH_COMMAND, case.expected)
                    return "/mock/data"
                end,
            },
            uv = {
                fs_stat = function()
                    return {}
                end,
            },
            opt = { rtp = { prepend = function() end } },
            g = {},
        },
        require = function(name)
            equal(name, "lazy")
            return { setup = function() end }
        end,
    })
    config()
    equal(env.GIT_SSH_COMMAND, case.expected)
end

local filters = require("config.file_filters")
for _, path in ipairs({
    "C:/project/.venv/a.py",
    [[C:\project\__pycache__\x.pyc]],
    "src/.git/config",
    "src/__azurite_db_blob.json.backup",
}) do
    assert(filters.is_ignored(path), path)
end
for _, path in ipairs({ "src/main.py", [[C:\project\src\main.py]], "src/legit.git.txt" }) do
    assert(not filters.is_ignored(path), path)
end

local runner = require("config.python")
equal(runner.command([[C:\project with spaces\test.py]], false), {
    "uv",
    "run",
    [[C:\project with spaces\test.py]],
})
equal(runner.command("/tmp/project with spaces/test.py", true), {
    "uv",
    "run",
    "ipython",
    "-i",
    "/tmp/project with spaces/test.py",
})

local formatting = require("config.format")
local format_options
package.loaded.conform = {
    format = function(opts)
        format_options = opts
    end,
}
formatting.format()
equal(format_options, { async = false, timeout_ms = 5000, lsp_format = "fallback" })
formatting.format({ timeout_ms = 1000, bufnr = 12 })
equal(format_options.timeout_ms, 1000)
equal(format_options.bufnr, 12)
local formatter_config = dofile("lua/plugins/formatting.lua").opts
equal(formatter_config.formatters_by_ft.python, { "ruff_format" })
equal(formatter_config.formatters_by_ft.lua, { "stylua" })
assert(formatter_config.format_on_save == nil)

local tools = require("config.tools")
local available = {}
tools.available = function(name)
    return available[name] == true
end
local packages = {}
for _, entry in ipairs(tools.install_list()) do
    assert(not packages[entry[1]], "Duplicate package: " .. entry[1])
    packages[entry[1]] = entry
end
assert(not packages.prettier.condition())
available.npm = true
assert(packages.prettier.condition())
available.prettier = true
assert(not packages.prettier.condition())
assert(not packages.ty.condition())
available.ty = true
assert(not packages.ty.condition())
available.ty = false
available.python = true
assert(packages.ty.condition())
available.python = false
available.python3 = true
assert(packages.ty.condition())

local installed, enabled
package.loaded["blink.cmp"] = {
    get_lsp_capabilities = function()
        return { textDocument = { completion = { completionItem = { snippetSupport = true } } } }
    end,
}
package.loaded["mason-tool-installer"] = {
    setup = function(opts)
        installed = opts.ensure_installed
    end,
}
package.loaded.schemastore = {
    json = {
        schemas = function()
            return { { name = "test-json" } }
        end,
    },
    yaml = {
        schemas = function()
            return { ["test-schema"] = { "*.yaml" } }
        end,
    },
}
tools.report_missing_prerequisites = function() end
vim.lsp.enable = function(names)
    enabled = names
end
dofile("lua/plugins/lsp.lua")[2].config()
equal(#installed, #tools.definitions)
for _, name in ipairs({ "ty", "ruff", "lua_ls", "jsonls", "yamlls", "clangd", "rust_analyzer" }) do
    assert(vim.tbl_contains(enabled, name), name)
    assert(vim.lsp.config[name].capabilities.textDocument.completion.completionItem.snippetSupport, name)
end
equal(vim.lsp.config.lua_ls.settings.Lua.completion.callSnippet, "Replace")
equal(vim.lsp.config.ruff.init_options.settings.showSyntaxErrors, false)
equal(vim.lsp.config.jsonls.settings.json.schemas, { { name = "test-json" } })
equal(vim.lsp.config.yamlls.settings.yaml.schemaStore, { enable = false, url = "" })

local original_clients, original_client = vim.lsp.get_clients, vim.lsp.get_client_by_id
local clients = {
    {
        id = 1,
        name = "ty",
        server_capabilities = {},
        supports_method = function()
            return true
        end,
    },
    {
        id = 2,
        name = "ruff",
        server_capabilities = {},
        supports_method = function()
            return true
        end,
    },
}
vim.lsp.get_clients = function()
    return clients
end
vim.lsp.get_client_by_id = function(id)
    return clients[id]
end
package.loaded["telescope.builtin"] = setmetatable({}, {
    __index = function()
        return function() end
    end,
})
local bufnr = vim.api.nvim_get_current_buf()
local attach = vim.api.nvim_get_autocmds({ group = "editor-lsp-attach", event = "LspAttach" })[1].callback
local detach = vim.api.nvim_get_autocmds({ group = "editor-lsp-attach", event = "LspDetach" })[1].callback
attach({ buf = bufnr, data = { client_id = 1 } })
attach({ buf = bufnr, data = { client_id = 2 } })
equal(clients[2].server_capabilities.hoverProvider, false)
equal(#vim.api.nvim_get_autocmds({ group = "editor-lsp-highlight", buffer = bufnr }), 4)
detach({ buf = bufnr, data = { client_id = 2 } })
equal(#vim.api.nvim_get_autocmds({ group = "editor-lsp-highlight", buffer = bufnr }), 4)
clients = { clients[1] }
detach({ buf = bufnr, data = { client_id = 1 } })
equal(#vim.api.nvim_get_autocmds({ group = "editor-lsp-highlight", buffer = bufnr }), 0)
local original_enabled, original_enable = vim.lsp.inlay_hint.is_enabled, vim.lsp.inlay_hint.enable
vim.lsp.inlay_hint.is_enabled = function(filter)
    equal(filter, { bufnr = bufnr })
    return false
end
local toggled = false
vim.lsp.inlay_hint.enable = function(value, filter)
    equal(value, true)
    equal(filter, { bufnr = bufnr })
    toggled = true
end
vim.fn.maparg("<leader>th", "n", false, true).callback()
assert(toggled, "Inlay hint mapping must toggle only the current buffer")
vim.lsp.inlay_hint.is_enabled, vim.lsp.inlay_hint.enable = original_enabled, original_enable
vim.lsp.get_clients, vim.lsp.get_client_by_id = original_clients, original_client

local original_system, original_executable = vim.system, vim.fn.executable
for _, windows in ipairs({ true, false }) do
    package.loaded["config.platform"] = { is_windows = windows }
    local commands = {}
    vim.fn.executable = function()
        return 1
    end
    vim.system = function(command, opts)
        equal(opts.cwd, "plugin path with spaces")
        commands[#commands + 1] = command
        return {
            wait = function()
                return { code = 0 }
            end,
        }
    end
    dofile("lua/plugins/telescope.lua")[1].dependencies[3].build({ dir = "plugin path with spaces" })
    equal(commands[1][1], windows and "cmake" or "make")
    equal(#commands, windows and 2 or 1)
end
vim.system, vim.fn.executable = original_system, original_executable

for _, path in ipairs(vim.fn.glob("lua/**/*.lua", false, true)) do
    assert(loadfile(path), path)
end
assert(loadfile("init.lua"))
print(
    "PASS: Git SSH selection, filters, argv, formatting, tool ownership, LSP configuration, platform builds, Lua syntax"
)
