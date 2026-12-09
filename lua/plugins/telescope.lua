if package.config:sub(1, 1) == "/" then
    FZF_BUILD = "make"
else
    FZF_BUILD = "cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release --target install"
end
return {
    {
        "nvim-telescope/telescope.nvim",
        version = "v0.2.1",
        dependencies = {
            "nvim-lua/plenary.nvim",
            -- { "nvim-telescope/telescope-fzf-native.nvim", build = FZF_BUILD },
        },
        defaults = {
            find_command = { "rg", "--hidden", "--ignore-case" },
        },
        config = function()
            local builtin = require("telescope.builtin")

            require("telescope").setup({
                pickers = {
                    find_files = { theme = "ivy" },
                },
                extensions = {
                    fzf = { theme = "ivy" },
                },
            })

            if package.config:sub(1, 1) == "/" then
                require("telescope").load_extension("fzf")
            end

            vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope find [F]iles" })
            vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Telescope live [G]rep" })
            vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Telescope [B]uffers" })
            vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Telescope [H]elp tags" })
            vim.keymap.set("n", "<leader>fd", builtin.diagnostics, { desc = "Telescope [D]iagnostics" })
        end,
    },
    {
        "nvim-telescope/telescope-ui-select.nvim",
        config = function()
            require("telescope").setup({
                defaults = {
                    file_ignore_patterns = {
                        ".git/*",
                        ".venv",
                        "uv.lock",
                        "__pycache__",
                        ".ruff_cache",
                        "__queuestorage__",
                        "__blobstorage__",
                        "pytest_cache",
                    },
                },
                pickers = {
                    find_files = { hidden = true, no_ignore = true },
                    live_grep = { hidden = true },
                },
                extensions = {
                    ["ui-select"] = {
                        require("telescope.themes").get_dropdown({}),
                    },
                },
            })
            require("telescope").load_extension("ui-select")
        end,
    },
}
