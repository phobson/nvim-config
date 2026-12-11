-- Run from the config directory: nvim --headless -u NONE -l tests/smoke.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())

local function equal(actual, expected)
    assert(vim.deep_equal(actual, expected), vim.inspect({ actual = actual, expected = expected }))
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
assert(formatting.client_filter("json")({ name = "null-ls" }))
assert(not formatting.client_filter("json")({ name = "jsonls" }))
assert(formatting.client_filter("python")({ name = "ruff" }))
assert(not formatting.client_filter("python")({ name = "ty" }))
assert(formatting.client_filter("lua")({ name = "lua_ls" }))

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

local installed, mason_options, enabled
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
package.loaded["mason-lspconfig"] = {
    setup = function(opts)
        mason_options = opts
    end,
}
tools.report_missing_prerequisites = function() end
vim.lsp.enable = function(names)
    enabled = names
end
dofile("lua/plugins/lsp.lua")[2].config()
equal(#installed, #tools.definitions)
assert(mason_options.automatic_enable == false)
equal(#enabled, 5)
for _, name in ipairs(enabled) do
    assert(vim.lsp.config[name].capabilities.textDocument.completion.completionItem.snippetSupport, name)
end
equal(vim.lsp.config.lua_ls.settings.Lua.completion.callSnippet, "Replace")
equal(vim.lsp.config.ruff.init_options.settings.showSyntaxErrors, false)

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
print("PASS: filters, argv, formatting, tool ownership, LSP configuration, platform builds, Lua syntax")
