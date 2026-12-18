local is_windows = require("config.platform").is_windows

return {
    {
        "nvim-telescope/telescope.nvim",
        version = "v0.2.1",
        dependencies = {
            "nvim-lua/plenary.nvim",
            "nvim-telescope/telescope-ui-select.nvim",
            {
                "nvim-telescope/telescope-fzf-native.nvim",
                build = function(plugin)
                    -- Run commands directly so this also works with Windows PowerShell 5.1.
                    local commands = { { "make" } }
                    if is_windows then
                        if vim.fn.executable("cmake") ~= 1 then
                            error("Cannot build telescope-fzf-native: install CMake and restart Neovim.")
                        end
                        if
                            vim.fn.executable("nmake") ~= 1
                            and vim.fn.executable("ninja") ~= 1
                            and vim.fn.executable("cl") ~= 1
                            and vim.fn.executable("clang-cl") ~= 1
                        then
                            error(
                                "Cannot build telescope-fzf-native: install Microsoft C++ Build Tools "
                                    .. "(including the C++ workload and Windows SDK), then restart Neovim."
                            )
                        end
                        commands = {
                            { "cmake", "-S", ".", "-B", "build", "-DCMAKE_BUILD_TYPE=Release" },
                            { "cmake", "--build", "build", "--config", "Release", "--target", "install" },
                        }
                    end
                    for _, command in ipairs(commands) do
                        if vim.fn.executable(command[1]) ~= 1 then
                            error("Cannot build telescope-fzf-native: install " .. command[1] .. " and restart Neovim.")
                        end
                        local result = vim.system(command, { cwd = plugin.dir, text = true }):wait()
                        if result.code ~= 0 then
                            error(
                                "telescope-fzf-native build failed:\n" .. (result.stdout or "") .. (result.stderr or "")
                            )
                        end
                    end
                end,
            },
        },
        config = function()
            local builtin = require("telescope.builtin")
            local telescope = require("telescope")
            local file_filters = require("config.file_filters")

            telescope.setup({
                defaults = {
                    file_ignore_patterns = file_filters.telescope_patterns(),
                },
                pickers = {
                    find_files = {
                        find_command = function()
                            return vim.list_extend({ "rg", "--files", "--color", "never" }, file_filters.ripgrep_args())
                        end,
                    },
                    live_grep = {
                        additional_args = file_filters.ripgrep_args,
                    },
                },
                extensions = {
                    ["ui-select"] = {
                        require("telescope.themes").get_dropdown({}),
                    },
                },
            })

            vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope find [F]iles" })
            vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Telescope live [G]rep" })
            vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Telescope [B]uffers" })
            vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Telescope [H]elp tags" })
            vim.keymap.set("n", "<leader>fd", builtin.diagnostics, { desc = "Telescope [D]iagnostics" })

            -- Native sorting is optional; a missing compiler/DLL must not break Telescope.
            pcall(telescope.load_extension, "fzf")
            telescope.load_extension("ui-select")
        end,
    },
}
