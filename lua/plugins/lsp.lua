return {
    {
        "folke/lazydev.nvim",
        ft = "lua",
        opts = {
            library = {
                { path = "${3rd}/luv/library", words = { "vim%.uv" } },
            },
        },
    },
    {
        "neovim/nvim-lspconfig",
        dependencies = {
            { "mason-org/mason.nvim", opts = {} },
            "WhoIsSethDaniel/mason-tool-installer.nvim",
            { "j-hui/fidget.nvim", opts = {} },
            "saghen/blink.cmp",
            "b0o/SchemaStore.nvim",
        },
        config = function()
            local methods = vim.lsp.protocol.Methods
            local highlight_group = vim.api.nvim_create_augroup("editor-lsp-highlight", { clear = true })

            -- One set of callbacks per buffer, even when multiple servers attach.
            local function update_highlights(bufnr, detached_id)
                vim.api.nvim_clear_autocmds({ group = highlight_group, buffer = bufnr })
                for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
                    if
                        client.id ~= detached_id
                        and client:supports_method(methods.textDocument_documentHighlight, bufnr)
                    then
                        vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
                            group = highlight_group,
                            buffer = bufnr,
                            callback = vim.lsp.buf.document_highlight,
                        })
                        vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
                            group = highlight_group,
                            buffer = bufnr,
                            callback = vim.lsp.buf.clear_references,
                        })
                        break
                    end
                end
            end

            local attach_group = vim.api.nvim_create_augroup("editor-lsp-attach", { clear = true })
            vim.api.nvim_create_autocmd("LspAttach", {
                group = attach_group,
                callback = function(event)
                    local client = vim.lsp.get_client_by_id(event.data.client_id)
                    if not client then
                        return
                    end
                    if client.name == "ruff" then
                        client.server_capabilities.hoverProvider = false
                    end

                    local function map(keys, action, desc, mode)
                        vim.keymap.set(mode or "n", keys, action, { buffer = event.buf, desc = "LSP: " .. desc })
                    end
                    local telescope = require("telescope.builtin")
                    -- Retain the existing keys; other LSP actions use Neovim's defaults.
                    map("gca", vim.lsp.buf.code_action, "Code action", { "n", "x" })
                    map("grr", telescope.lsp_references, "References", { "n", "v" })
                    map("gri", telescope.lsp_implementations, "Implementation")
                    map("grd", telescope.lsp_definitions, "Definition")
                    map("grD", vim.lsp.buf.declaration, "Declaration")
                    map("gO", telescope.lsp_document_symbols, "Document symbols")
                    map("gW", telescope.lsp_dynamic_workspace_symbols, "Workspace symbols")
                    map("grt", telescope.lsp_type_definitions, "Type definition")

                    if client:supports_method(methods.textDocument_inlayHint, event.buf) then
                        map("<leader>th", function()
                            local filter = { bufnr = event.buf }
                            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
                        end, "Toggle inlay hints")
                    end
                    update_highlights(event.buf)
                end,
            })
            vim.api.nvim_create_autocmd("LspDetach", {
                group = attach_group,
                callback = function(event)
                    vim.lsp.util.buf_clear_references(event.buf)
                    update_highlights(event.buf, event.data.client_id)
                end,
            })

            vim.diagnostic.config({
                severity_sort = true,
                float = { source = "if_many" },
                underline = { severity = vim.diagnostic.severity.ERROR },
                signs = vim.g.have_nerd_font and {
                    text = {
                        [vim.diagnostic.severity.ERROR] = "󰅚 ",
                        [vim.diagnostic.severity.WARN] = "󰀪 ",
                        [vim.diagnostic.severity.INFO] = "󰋽 ",
                        [vim.diagnostic.severity.HINT] = "󰌶 ",
                    },
                } or {},
                virtual_text = { source = "if_many", spacing = 2 },
            })

            vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })
            local schemastore = require("schemastore")
            local servers = {
                ty = {},
                ruff = { init_options = { settings = { showSyntaxErrors = false } } },
                lua_ls = { settings = { Lua = { completion = { callSnippet = "Replace" } } } },
                jsonls = {
                    settings = {
                        json = { schemas = schemastore.json.schemas(), validate = { enable = true } },
                    },
                },
                yamlls = {
                    settings = {
                        yaml = {
                            schemaStore = { enable = false, url = "" },
                            schemas = schemastore.yaml.schemas(),
                        },
                    },
                },
                clangd = {},
                rust_analyzer = {},
            }
            for name, config in pairs(servers) do
                vim.lsp.config(name, config)
            end
            vim.lsp.enable(vim.tbl_keys(servers))

            local tools = require("config.tools")
            require("mason-tool-installer").setup({
                ensure_installed = tools.install_list(),
                integrations = {
                    ["mason-lspconfig"] = false,
                    ["mason-null-ls"] = false,
                    ["mason-nvim-dap"] = false,
                },
            })
            vim.schedule(tools.report_missing_prerequisites)
        end,
    },
}
