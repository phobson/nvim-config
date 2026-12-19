return {
    "saghen/blink.cmp",
    dependencies = { "rafamadriz/friendly-snippets" },
    version = "1.9.*",
    ---@module "blink.cmp"
    ---@type blink.cmp.Config
    opts = {
        keymap = {
            preset = "default",
            ["<CR>"] = { "accept", "fallback" },
        },
        signature = { enabled = true },
        completion = { documentation = { auto_show = true } },
        fuzzy = { implementation = "prefer_rust_with_warning" },
    },
}
