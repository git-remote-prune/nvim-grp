-- Treesitter: fast, accurate syntax highlighting.
-- The parser list is collected from lua/languages/*.lua, so enabling or
-- disabling a language updates this automatically.
-- Requires: the `tree-sitter` CLI and a C compiler (see docs/02).
return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      local ts = require("nvim-treesitter")
      local languages = require("languages")
      if require("core.settings").treesitter.auto_install then
        if vim.fn.executable("tree-sitter") == 1 then
          local parsers = languages.treesitter_parsers()
          ts.install(parsers)
          -- A parser whose query files went missing (e.g. its query link was removed) counts
          -- as installed, so ts.install() skips it and the language gets no highlighting.
          -- Reinstall those.
          local query_dir = vim.fn.stdpath("data") .. "/site/queries/"
          local plugin_queries = require("lazy.core.config").plugins["nvim-treesitter"].dir .. "/runtime/queries/"
          local broken = vim.tbl_filter(function(lang)
            return vim.list_contains(ts.get_installed("parsers"), lang)
              and vim.uv.fs_stat(plugin_queries .. lang) ~= nil
              and vim.uv.fs_stat(query_dir .. lang) == nil
          end, parsers)
          if #broken > 0 then
            ts.install(broken, { force = true })
          end
        else
          require("core.util").notify_once(
            "ts-cli",
            "Treesitter parsers can't be installed: the `tree-sitter` CLI is not on PATH.\n"
              .. "Install it (npm i -g tree-sitter-cli) or set treesitter.auto_install = false. See :checkhealth core"
          )
        end
      end

      -- Filetype -> parser name mapping. Neovim only knows some pairs itself
      -- (e.g. it does not map `cs` to `c_sharp`), so register them here.
      -- Only single-parser languages are mapped; multi-parser ones are ambiguous.
      for _, name in ipairs(languages.names()) do
        local lang = languages.get(name)
        local parsers = lang.treesitter or {}
        if #parsers == 1 then
          for _, ft in ipairs(lang.filetypes) do
            vim.treesitter.language.register(parsers[1], ft)
          end
        end
      end

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("UserTreesitterStart", { clear = true }),
        callback = function(ev)
          -- pcall: no parser yet (still installing) must not raise an error
          pcall(vim.treesitter.start, ev.buf)
        end,
      })
    end,
  },
}
