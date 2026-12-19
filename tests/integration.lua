-- Run with the normal configuration:
-- nvim --headless -i NONE "+luafile tests/integration.lua"
local root = vim.fn.tempname() .. " nvim parity"
vim.fn.mkdir(root .. "/.git", "p")

local function check(condition, message)
    assert(condition, message)
    io.stdout:write("PASS: " .. message .. "\n")
end

local function open(name, lines, expected)
    local path = root .. "/" .. name
    vim.fn.writefile(lines, path)
    vim.cmd.edit(vim.fn.fnameescape(path))
    if not expected then
        return path
    end
    check(
        vim.wait(30000, function()
            for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
                if client.name == expected and client.initialized then
                    return true
                end
            end
            return false
        end, 100),
        name .. " attaches " .. expected
    )
    return path
end

local function picker_results(start, expected, message)
    start()
    local prompt = vim.api.nvim_get_current_buf()
    local picker = require("telescope.actions.state").get_current_picker(prompt)
    check(
        vim.wait(10000, function()
            return picker.manager and picker.manager:num_results() >= expected
        end, 100),
        message
    )
    require("telescope.actions").close(prompt)
    vim.cmd.stopinsert()
end

local function run()
    -- nvim-tree uses silent! to clear netrw's optional, possibly absent augroup.
    if vim.v.errmsg == "E216: No such group or event: FileExplorer *" then
        vim.v.errmsg = ""
    end
    check(require("config.platform").is_windows == (vim.fn.has("win32") == 1), "native platform detection")
    local tools = require("config.tools")
    for _, tool in ipairs(tools.definitions) do
        check(tools.available(tool.executable), "executable: " .. tool.executable)
    end
    check(pcall(require("telescope").load_extension, "fzf"), "native fzf extension loads")
    require("nvim-tree.api").tree.open()
    require("nvim-tree.api").tree.close()
    io.stdout:write("PASS: file tree opens and closes\n")

    vim.fn.writefile({
        "[project]",
        'name = "nvim-parity"',
        'version = "0.0.0"',
        'requires-python = ">=3.11"',
    }, root .. "/pyproject.toml")
    open("sample.py", { "import os", 'answer: int = "wrong"', "print(answer)" }, "ty")
    check(
        vim.wait(15000, function()
            return #vim.lsp.get_clients({ name = "ruff", bufnr = 0 }) == 1 and #vim.diagnostic.get(0) > 0
        end, 100),
        "Python diagnostics and Ruff attachment"
    )
    local ty = vim.lsp.get_clients({ name = "ty", bufnr = 0 })[1]
    check(
        not vim.lsp.get_clients({ name = "ruff", bufnr = 0 })[1].server_capabilities.hoverProvider,
        "ty owns Python hover"
    )
    local definition = ty:request_sync("textDocument/definition", {
        textDocument = { uri = vim.uri_from_bufnr(0) },
        position = { line = 2, character = 8 },
    }, 10000, 0)
    check(
        definition and not definition.err and definition.result and not vim.tbl_isempty(definition.result),
        "Python go-to-definition"
    )
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "answer=1", "print( answer )" })
    require("config.format").format()
    check(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == "answer = 1", "Python formatting uses Ruff")
    vim.cmd("silent write")

    open("sample.lua", { "local answer = vim.api.nvim_get_current_buf()", "print(answer)" }, "lua_ls")
    check(vim.lsp.config.lua_ls.settings.Lua.completion.callSnippet == "Replace", "Lua settings applied")
    local lua_client = vim.lsp.get_clients({ name = "lua_ls", bufnr = 0 })[1]
    check(
        lua_client.config.capabilities.textDocument.completion.completionItem.snippetSupport,
        "completion capabilities applied to attached server"
    )
    local completion = lua_client:request_sync("textDocument/completion", {
        textDocument = { uri = vim.uri_from_bufnr(0) },
        position = { line = 0, character = 23 },
    }, 10000, 0)
    check(completion and not completion.err, "language-server completion request")
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "local answer=1", "print(answer)" })
    require("config.format").format()
    check(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == "local answer = 1", "Lua formats with StyLua")
    vim.cmd("write")

    open("sample.json", { '{"answer":1}' }, "jsonls")
    check(#vim.lsp.config.jsonls.settings.json.schemas > 0, "JSON schema catalog configured")
    require("config.format").format()
    check(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == '{ "answer": 1 }', "JSON formats with Prettier")
    vim.cmd("write")

    open("sample.yaml", { "answer:    1" }, "yamlls")
    check(not vim.tbl_isempty(vim.lsp.config.yamlls.settings.yaml.schemas), "YAML schema catalog configured")
    require("config.format").format()
    check(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == "answer: 1", "YAML formats with Prettier")
    vim.cmd("write")
    open("sample.md", { "#   Heading" })
    require("config.format").format()
    check(vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == "# Heading", "Markdown formats with Prettier")
    vim.cmd("write")
    open("sample.sh", { "if true;then", "echo ok", "fi" })
    require("config.format").format()
    check(vim.api.nvim_buf_get_lines(0, 1, 2, false)[1] == "    echo ok", "shell formats with shfmt")
    vim.cmd("write")

    open("sample.c", { "int main(void) { return 0; }" }, "clangd")
    vim.fn.mkdir(root .. "/src", "p")
    vim.fn.writefile({
        "[package]",
        'name = "nvim-parity"',
        'version = "0.1.0"',
        'edition = "2021"',
    }, root .. "/Cargo.toml")
    open("src/main.rs", { "fn main() {}" }, "rust_analyzer")

    local filters = require("config.file_filters")
    vim.fn.mkdir(root .. "/.pytest_cache", "p")
    vim.fn.writefile({ "hidden marker" }, root .. "/.pytest_cache/hidden.py")
    local command = vim.list_extend({ "rg", "--files" }, filters.ripgrep_args())
    local files = vim.system(command, { cwd = root, text = true }):wait()
    check(
        files.code == 0 and files.stdout:find("sample.py", 1, true) and not files.stdout:find("hidden.py", 1, true),
        "ripgrep files and exclusions in a path with spaces"
    )
    local grep = vim.system(
        vim.list_extend({ "rg", "--line-number", "answer" }, filters.ripgrep_args()),
        { cwd = root, text = true }
    ):wait()
    check(grep.code == 0 and grep.stdout:find("sample.py", 1, true), "ripgrep content search")
    picker_results(function()
        require("telescope.builtin").find_files({ cwd = root })
    end, 7, "Telescope find-files picker")
    picker_results(function()
        require("telescope.builtin").live_grep({ cwd = root, default_text = "answer" })
    end, 1, "Telescope live-grep picker")

    local path = root .. "/runner with spaces.py"
    vim.fn.writefile({ 'print("parity-runner-ok")' }, path)
    local result = vim.system(require("config.python").command(path, false), { cwd = root, text = true }):wait()
    check(
        result.code == 0 and result.stdout:find("parity-runner-ok", 1, true),
        "uv Python argv execution: " .. (result.stderr or "")
    )
    vim.cmd.edit(vim.fn.fnameescape(path))
    local job = require("config.python").run(false)
    check(job > 0 and vim.fn.jobwait({ job }, 30000)[1] == 0, "Python keybinding terminal runner")
    vim.cmd.stopinsert()
    check(
        table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n"):find("parity-runner-ok", 1, true),
        "Python terminal displays output"
    )
    vim.api.nvim_exec_autocmds("InsertEnter", { modeline = false })
    check(package.loaded["blink.cmp"] ~= nil, "Blink loads")
    local ok = pcall(vim.fn.eval, vim.fn.maparg("<M-l>", "i"))
    check(ok, "Copilot acceptance expression evaluates")
    check(vim.v.errmsg == "", "no recorded editor errors: " .. vim.v.errmsg)
end

vim.schedule(function()
    local ok, err = xpcall(run, debug.traceback)
    for _, client in ipairs(vim.lsp.get_clients()) do
        client:stop()
    end
    vim.wait(3000, function()
        return #vim.lsp.get_clients() == 0
    end, 100)
    vim.cmd("silent! %bwipeout!")
    vim.fn.delete(root, "rf")
    if not ok then
        vim.api.nvim_err_writeln(err)
        vim.cmd("cquit 1")
    else
        io.stdout:write("PASS: full integration suite\n")
        vim.cmd("qa!")
    end
end)
