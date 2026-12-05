-- SQL: sqls (LSP: completion, hover, diagnostics), sqlfluff (format + lint).
-- Syntax highlighting and completion work without a database connection.
-- This setup does NOT connect to databases. For that, add vim-dadbod (see docs/04).
--
-- sqlfluff needs a dialect. Default is "ansi". Change it to match your database:
-- ansi, postgres, mysql, tsql, sqlite, oracle, bigquery, snowflake, ...
local dialect = "ansi"

return {
  filetypes = { "sql", "mysql", "plsql" },
  requires = { "python3|python" }, -- must be on PATH for Mason to install the tools
  options = { tabstop = 2, shiftwidth = 2, softtabstop = 2, expandtab = true },
  treesitter = { "sql" },

  servers = {
    sqls = {},
  },

  formatters = { "sqlfluff" },
  formatter_opts = {
    sqlfluff = { args = { "format", "--dialect", dialect, "-" } },
  },

  linters = { "sqlfluff" },
  linter_opts = {
    sqlfluff = { args = { "lint", "--format", "json", "--dialect", dialect } },
  },

  tools = { "sqls", "sqlfluff" },
}
