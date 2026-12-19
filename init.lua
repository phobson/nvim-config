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
vim.cmd.colorscheme("colorrex")
-- local IS_OMARCHY = tonumber(os.getenv("IS_OMARCHY")) == 1
--
-- if IS_OMARCHY then
--     -- Omarchy controls its own theme.
--     require("omarchy-theme").setup()
-- end
