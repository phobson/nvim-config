local M = {}

-- Shared file/directory name filters, matched case-sensitively at any depth.
-- "*" matches zero or more characters; "?" matches exactly one character.
-- Wildcards never cross directory separators. Other characters are literal.
-- Use names, not paths; hiding a directory also hides all its contents.
M.names = {
    ".git",
    ".venv",
    "__pycache__",
    ".pytest_cache",
    ".ruff_cache",
    "uv.lock",
    "__queuestorage__",
    "__blobstorage__",
    "__azurite_db_*.json*",
}

local function name_pattern(name)
    local pattern = name:gsub(".", function(char)
        if char == "*" then
            return "[^/\\]*"
        elseif char == "?" then
            return "[^/\\]"
        end
        return vim.pesc(char)
    end)
    return pattern
end

function M.is_ignored(path)
    for component in path:gsub("\\", "/"):gmatch("[^/]+") do
        for _, name in ipairs(M.names) do
            if component:match("^" .. name_pattern(name) .. "$") then
                return true
            end
        end
    end
    return false
end

function M.telescope_patterns()
    local patterns = {}
    for _, name in ipairs(M.names) do
        local escaped = name_pattern(name)
        vim.list_extend(patterns, {
            "^" .. escaped .. "$",
            "^" .. escaped .. "[/\\]",
            "[/\\]" .. escaped .. "$",
            "[/\\]" .. escaped .. "[/\\]",
        })
    end
    return patterns
end

function M.ripgrep_args()
    -- Explicit globs still apply with --no-ignore and prune excluded directories.
    local args = { "--hidden", "--no-ignore" }
    for _, name in ipairs(M.names) do
        -- Keep only our two wildcards active; repeated stars are not recursive.
        local escaped = name:gsub("%*+", "*"):gsub("([\\%[%]{}])", "\\%1")
        vim.list_extend(args, { "--glob", "!" .. escaped })
    end
    return args
end

return M
