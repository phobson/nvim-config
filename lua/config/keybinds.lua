vim.g.mapleader = " "
vim.g.have_nerd_font = true
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- windows (panes)
vim.keymap.set("n", "<C-h>", "<C-w><C-h>", { desc = "Move focus to the left window" })
vim.keymap.set("n", "<C-l>", "<C-w><C-l>", { desc = "Move focus to the right window" })
vim.keymap.set("n", "<C-j>", "<C-w><C-j>", { desc = "Move focus to the lower window" })
vim.keymap.set("n", "<C-k>", "<C-w><C-k>", { desc = "Move focus to the upper window" })

-- formatting/linting
vim.keymap.set("n", "<leader>lf", function()
    require("config.format").format()
end, { desc = "Format file using the configured provider" })

-- saving & quitting
vim.keymap.set("n", "<leader>www", ":wall<cr>", { desc = "Save everthing" })
vim.keymap.set("n", "<leader>wwq", ":wqall<cr>", { desc = "Save everything and quit" })
vim.keymap.set("n", "<leader>xxx", ":qa!<cr>", { desc = "Bail out! (quit and don't save" })

-- File Tree stuff
vim.keymap.set("n", "<leader>tt", ":NvimTreeToggle<cr>", { desc = "[T]oggle File [T]ree" })
vim.keymap.set("n", "<leader>tg", ":NvimTreeFindFile<cr>", { desc = "File [T]ree [G]o to file" })

-- running python files
vim.keymap.set("n", "<leader>py", function()
    require("config.python").run(false)
end, { desc = "Run the current file in uv" })
vim.keymap.set("n", "<leader>ipy", function()
    require("config.python").run(true)
end, { desc = "Run the current file in interactive IPython" })

local virtual_text_options
vim.keymap.set("n", "<leader>td", function()
    local current = vim.diagnostic.config().virtual_text
    if current then
        virtual_text_options = current
    end
    vim.diagnostic.config({ virtual_text = not current and (virtual_text_options or true) or false })
end, { desc = "Toggle inline diagnostic text" })

local virtual_lines_options
vim.keymap.set("n", "<leader>tl", function()
    local current = vim.diagnostic.config().virtual_lines
    if current then
        virtual_lines_options = current
    end
    vim.diagnostic.config({ virtual_lines = not current and (virtual_lines_options or true) or false })
end, { desc = "Toggle diagnostic lines" })
