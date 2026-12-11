return {
    "nvim-tree/nvim-tree.lua",
    verision = "*",
    lazy = false,
    dependencies = {
        "nvim-tree/nvim-web-devicons",
    },
    config = function()
        local file_filters = require("config.file_filters")

        require("nvim-tree").setup({
            view = {
                adaptive_size = true,
            },
            filters = {
                dotfiles = false,
                git_ignored = false,
                custom = file_filters.is_ignored,
            },
            renderer = {
                full_name = true,
                group_empty = true,
                indent_markers = { enable = true },
                icons = {
                    git_placement = "signcolumn",
                    show = { folder_arrow = true },
                },
            },
            actions = {
                change_dir = {
                    enable = false,
                    restrict_above_cwd = true,
                },
            },
        })
    end,
}
