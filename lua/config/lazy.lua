-- Preserve Git's SSH client selection when Lazy supplies GIT_SSH_COMMAND.
if not vim.env.GIT_SSH_COMMAND then
    local ssh_command = vim.fn.system({ "git", "config", "--get", "core.sshCommand" })
    if vim.v.shell_error == 0 then
        ssh_command = vim.trim(ssh_command)
        if ssh_command ~= "" then
            vim.env.GIT_SSH_COMMAND = ssh_command
        end
    end
end

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
    local lazyrepo = "https://github.com/folke/lazy.nvim.git"
    local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
    if vim.v.shell_error ~= 0 then
        vim.api.nvim_echo({
            { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
            { out, "WarningMsg" },
            { "\nPress any key to exit..." },
        }, true, {})
        vim.fn.getchar()
        os.exit(1)
    end
end
vim.opt.rtp:prepend(lazypath)

-- Setup lazy.nvim
require("lazy").setup({
    spec = {
        -- import your plugins
        { import = "plugins" },
    },
    -- Configure any other settings here. See the documentation for more details.
    -- colorscheme that will be used when installing plugins.
    install = { colorscheme = { "habamax" } },
    -- Check for plugin updates manually with :Lazy check.
    checker = { enabled = false },
    change_detection = { notify = false },
})

vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
vim.opt.termguicolors = true
