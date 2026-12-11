require("config.options")
require("config.keybinds")
require("config.lazy")

vim.api.nvim_create_autocmd("TextYankPost", {
    desc = "Highlight when yanking (copying) text",
    group = vim.api.nvim_create_augroup("kickstart-highlight-yank", { clear = true }),
    callback = function()
        vim.hl.on_yank()
    end,
})

local IS_OMARCHY = tonumber(os.getenv("IS_OMARCHY")) == 1

if not IS_OMARCHY then
    if not require("config.platform").is_windows then
        -- POSIX, including WSL.
        vim.cmd.colorscheme("everforest")
    else
        -- (Windows)
        vim.cmd.colorscheme("onedark")
    end
else
    -- Omarchy controls its own theme.
    require("omarchy-theme").setup()
end
