-- Formatting (conform.nvim). Formatters come from lua/languages/<lang>.lua.
-- Format on save runs per language; turn it off per language with format_on_save = false.
-- Toggle globally with :FormatToggle (or <leader>cf).
-- Manual format: <leader>lf
return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = "ConformInfo",
    keys = {
      {
        "<leader>lf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = { "n", "v" },
        desc = "LSP: Format buffer",
      },
    },
    opts = function()
      local languages = require("languages")
      return {
        formatters_by_ft = languages.formatters_by_ft(),
        formatters = languages.formatter_overrides(),
        default_format_opts = { lsp_format = "fallback" },
        format_on_save = function(bufnr)
          if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
            return nil
          end
          local lang = languages.for_filetype(vim.bo[bufnr].filetype)
          if lang and lang.format_on_save == false then
            return nil
          end
          return { timeout_ms = 2000, lsp_format = "fallback" }
        end,
      }
    end,
  },
}
