return {
    "stevearc/conform.nvim",
    opts = {
        formatters_by_ft = {
            python = { "ruff_format" },
            json = { "prettier" },
            jsonc = { "prettier" },
            yaml = { "prettier" },
            markdown = { "prettier" },
            lua = { "stylua" },
            sh = { "shfmt" },
            bash = { "shfmt" },
        },
        formatters = {
            shfmt = { prepend_args = { "-i", "4" } },
        },
    },
}
