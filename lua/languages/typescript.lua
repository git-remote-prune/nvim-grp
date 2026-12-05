-- TypeScript + JavaScript (incl. JSX/TSX): ts_ls, prettier (format), eslint_d (lint).
-- Requires Node.js on PATH. Project-local prettier/eslint are used when present.
-- Note: one file covers both languages. To give JavaScript its own rules, split
-- this into javascript.lua with filetypes = { "javascript", "javascriptreact" }.
return {
  filetypes = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
  requires = { "node", "npm" }, -- must be on PATH for Mason to install the tools
  options = { tabstop = 2, shiftwidth = 2, softtabstop = 2, expandtab = true },
  treesitter = { "typescript", "tsx", "javascript", "jsdoc" },

  servers = {
    ts_ls = {
      bin = "typescript-language-server", -- lspconfig's cmd is a function; this lets us check it
      config = {
        settings = {
          typescript = {
            inlayHints = {
              parameterNames = { enabled = "literals" },
              variableTypes = { enabled = false },
            },
          },
          javascript = {
            inlayHints = {
              parameterNames = { enabled = "literals" },
            },
          },
        },
      },
    },
  },

  formatters = { "prettier" },
  linters = { "eslint_d" },
  -- Run eslint_d only in projects that have an ESLint config (otherwise every
  -- file reports "No ESLint configuration found").
  linter_conditions = {
    eslint_d = function(buf)
      return vim.fs.root(buf, {
        "eslint.config.js",
        "eslint.config.mjs",
        "eslint.config.cjs",
        "eslint.config.ts",
        ".eslintrc",
        ".eslintrc.js",
        ".eslintrc.cjs",
        ".eslintrc.json",
        ".eslintrc.yml",
        ".eslintrc.yaml",
      }) ~= nil
    end,
  },

  tools = { "typescript-language-server", "prettier", "eslint_d" },
}
