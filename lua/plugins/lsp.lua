-- LSP core.
--   * mason.nvim               : installs language servers, formatters, linters
--                                (when: settings.tools.auto_install, see lua/core/tools.lua)
--   * nvim-lspconfig           : default server configs (used by vim.lsp.config)
--
-- Server definitions do NOT live here. They come from lua/languages/<lang>.lua.
-- Keymaps for LSP are defined once below and apply to every server.
local settings = require("core.settings")
local border = settings.ui.border

return {
  {
    -- Loaded at startup on purpose: setup() puts Mason's bin/ on PATH, which
    -- language servers and debug adapters need before they start.
    "mason-org/mason.nvim",
    lazy = false,
    build = ":MasonUpdate",
    opts = {
      ui = { border = border },
    },
    config = function(_, opts)
      require("mason").setup(opts)
      require("core.tools").setup()
    end,
    keys = {
      { "<leader>lM", "<cmd>Mason<cr>", desc = "LSP: Mason (install tools)" },
    },
  },
  {
    "neovim/nvim-lspconfig",
    lazy = false,
    dependencies = { "mason-org/mason.nvim" },
    config = function()
      -- Diagnostics display
      local S = vim.diagnostic.severity
      local icons = settings.ui.icons and { [S.ERROR] = " ", [S.WARN] = " ", [S.INFO] = " ", [S.HINT] = " " }
        or { [S.ERROR] = "E", [S.WARN] = "W", [S.INFO] = "I", [S.HINT] = "H" }
      vim.diagnostic.config({
        severity_sort = true,
        float = { border = border, source = "if_many" },
        underline = true,
        update_in_insert = false,
        virtual_text = { spacing = 4, prefix = icons and "●" or "*" },
        signs = { text = icons },
      })

      -- Configure every server declared by active languages, then enable the ones
      -- that are installed. A server starts only when a buffer of its filetype opens.
      local languages = require("languages")
      for name, server in pairs(languages.servers()) do
        vim.lsp.config(name, server.config or {})
      end
      languages.enable_servers()

      -- Keymaps applied to any buffer that gets an LSP client
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
        callback = function(ev)
          local buf = ev.buf
          local client = vim.lsp.get_client_by_id(ev.data.client_id)

          -- semantic_tokens = false in the language: keep the treesitter colours
          local lang = languages.for_filetype(vim.bo[buf].filetype)
          if lang and lang.semantic_tokens == false then
            if vim.lsp.semantic_tokens.enable then -- Neovim 0.12+
              vim.lsp.semantic_tokens.enable(false, { bufnr = buf, client_id = ev.data.client_id })
            else
              vim.lsp.semantic_tokens.stop(buf, ev.data.client_id)
            end
          end

          local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = "LSP: " .. desc })
          end

          -- Telescope pickers (loads telescope on first use)
          local function telescope(picker)
            return function()
              require("lazy").load({ plugins = { "telescope.nvim" } })
              require("telescope.builtin")[picker]()
            end
          end

          -- grr / gri / grn / gra follow Neovim 0.11's built-in LSP keys (a bare `gr`
          -- would make all of them wait for 'timeoutlen'); here they use Telescope.
          map("n", "gd", telescope("lsp_definitions"), "Go to definition")
          map("n", "grr", telescope("lsp_references"), "References")
          map("n", "gri", telescope("lsp_implementations"), "Implementations")
          map("n", "gy", telescope("lsp_type_definitions"), "Type definitions")
          map("n", "<leader>ls", telescope("lsp_document_symbols"), "Document symbols")
          map("n", "K", function()
            vim.lsp.buf.hover({ border = border })
          end, "Hover docs")
          map("n", "<leader>lr", vim.lsp.buf.rename, "Rename symbol")
          map({ "n", "v" }, "<leader>la", vim.lsp.buf.code_action, "Code action")
          map("n", "<leader>ld", vim.diagnostic.open_float, "Line diagnostics")
          map("n", "<leader>li", "<cmd>checkhealth vim.lsp<cr>", "Server info (checkhealth)")

          if client and client:supports_method("textDocument/inlayHint") then
            vim.lsp.inlay_hint.enable(true, { bufnr = buf })
          end
        end,
      })
    end,
  },
}
