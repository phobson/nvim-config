local M = {}

M.definitions = {
    { package = "lua-language-server", executable = "lua-language-server" },
    { package = "ruff", executable = "ruff" },
    { package = "ty", executable = "ty", prerequisite = "python", hint = "Install ty with: uv tool install ty" },
    { package = "json-lsp", executable = "vscode-json-language-server", prerequisite = "npm" },
    { package = "yaml-language-server", executable = "yaml-language-server", prerequisite = "npm" },
    { package = "clangd", executable = "clangd" },
    { package = "rust-analyzer", executable = "rust-analyzer" },
    { package = "stylua", executable = "stylua" },
    { package = "prettier", executable = "prettier", prerequisite = "npm" },
    { package = "shfmt", executable = "shfmt" },
}

function M.available(executable)
    return vim.fn.executable(executable) == 1
end

function M.prerequisite_available(prerequisite)
    return not prerequisite or M.available(prerequisite) or (prerequisite == "python" and M.available("python3"))
end

function M.install_list()
    local list = {}
    for _, tool in ipairs(M.definitions) do
        -- Capture each definition for the deferred installer condition.
        local executable, prerequisite = tool.executable, tool.prerequisite
        list[#list + 1] = {
            tool.package,
            condition = function()
                return not M.available(executable) and M.prerequisite_available(prerequisite)
            end,
        }
    end
    return list
end

function M.report_missing_prerequisites()
    local missing = {}
    for _, tool in ipairs(M.definitions) do
        if not M.available(tool.executable) and not M.prerequisite_available(tool.prerequisite) then
            missing[#missing + 1] = tool.executable
                .. ": "
                .. (tool.hint or ("install " .. tool.prerequisite .. " and restart Neovim"))
        end
    end
    if #missing > 0 then
        vim.notify("Missing editor tools:\n" .. table.concat(missing, "\n"), vim.log.levels.WARN)
    end
end

return M
