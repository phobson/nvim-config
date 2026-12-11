local M = {}

function M.command(path, interactive)
    local command = { "uv", "run" }
    if interactive then
        vim.list_extend(command, { "ipython", "-i" })
    end
    command[#command + 1] = path
    return command
end

function M.run(interactive)
    local path = vim.api.nvim_buf_get_name(0)
    if path == "" then
        vim.notify("Save the Python file before running it.", vim.log.levels.WARN)
        return
    end
    if vim.fn.executable("uv") ~= 1 then
        vim.notify("Install uv and make it available on PATH.", vim.log.levels.ERROR)
        return
    end
    vim.cmd.update()
    local command = M.command(path, interactive)
    vim.cmd("botright split")
    vim.cmd.enew()
    local job = vim.fn.jobstart(command, { term = true })
    vim.cmd.startinsert()
    return job
end

return M
