local M = {}

function M.format(opts)
    return require("conform").format(vim.tbl_extend("force", {
        async = false,
        timeout_ms = 5000,
        lsp_format = "fallback",
    }, opts or {}))
end

return M
