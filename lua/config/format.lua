local M = {}

local external_filetypes = {
    json = true,
    jsonc = true,
    yaml = true,
    markdown = true,
    sh = true,
    bash = true,
}

function M.client_filter(filetype)
    return function(client)
        if external_filetypes[filetype] then
            return client.name == "null-ls"
        end
        if filetype == "python" then
            return client.name == "ruff"
        end
        return client.name ~= "null-ls"
    end
end

function M.format(opts)
    opts = vim.tbl_extend("force", {
        async = false,
        timeout_ms = 5000,
        filter = M.client_filter(vim.bo.filetype),
    }, opts or {})
    vim.lsp.buf.format(opts)
end

return M
