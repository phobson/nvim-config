return {
    "nvimtools/none-ls.nvim",
    dependencies = {
        "nvimtools/none-ls-extras.nvim",
    },
    config = function()
        local null_ls = require("null-ls")
        local sources = {
            -- require("none-ls.formatting.ruff").with({ extra_args = { "--extend-select", "I" } }),
            -- require("none-ls.formatting.ruff_format"),
            -- null_ls.builtins.formatting.ruff.with({ extra_args = { "--extend-select", "I" } }),
            -- null_ls.builtins.formatting.ruff_format,
            null_ls.builtins.formatting.prettier.with({ filetypes = { "json", "jsonc", "yaml", "markdown" } }),
            null_ls.builtins.formatting.shfmt.with({ args = { "-i", "4" } }),
            -- null_ls.builtins.diagnostics.ruff,
        }
        null_ls.setup({ sources = sources })
    end,
}
