-- Treesitter: fast, accurate syntax highlighting.
-- The parser list is collected from lua/languages/*.lua, so enabling or
-- disabling a language updates this automatically.
--
-- nvim-treesitter's `main` branch compiles parsers with the `tree-sitter` CLI and a
-- C compiler. When the CLI is missing it is installed with Mason (the official
-- release binary), then the parsers are installed; open buffers get highlighting
-- as soon as their parser is ready, without a restart. A C compiler can't be
-- installed for you: see docs/02 and :checkhealth core.
local util = require("core.util")

local function has_cli()
  return vim.fn.executable("tree-sitter") == 1
end

-- Start highlighting in loaded buffers that don't have it yet (their parser was
-- still being installed when they were opened).
local function start_open_buffers()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if
      vim.api.nvim_buf_is_loaded(buf)
      and vim.bo[buf].filetype ~= ""
      and not vim.treesitter.highlighter.active[buf]
    then
      pcall(vim.treesitter.start, buf)
    end
  end
end

local function install_parsers()
  local ts = require("nvim-treesitter")
  local parsers = require("languages").treesitter_parsers()
  local task = ts.install(parsers)
  task:await(function()
    vim.schedule(start_open_buffers)
  end)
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
    ts.install(broken, { force = true }):await(function()
      vim.schedule(start_open_buffers)
    end)
  end
end

-- Install the tree-sitter CLI with Mason, then the parsers. Mason puts its bin/ on
-- PATH; vim.system() (used by nvim-treesitter) also runs Mason's .cmd wrappers on Windows.
local function install_cli_then_parsers()
  require("lazy").load({ plugins = { "mason.nvim" } })
  local ok, reg = pcall(require, "mason-registry")
  if not ok then
    return util.notify_once(
      "ts-cli",
      "Treesitter parsers can't be installed: the `tree-sitter` CLI is not on PATH and Mason is unavailable.\n"
        .. "Install tree-sitter-cli (see docs/02) or set treesitter.auto_install = false."
    )
  end
  reg.refresh(function()
    vim.schedule(function()
      local pkg = reg.get_package("tree-sitter-cli")
      if pkg:is_installed() then
        return install_parsers()
      end
      vim.notify("Installing the tree-sitter CLI (needed to build syntax highlighting parsers)")
      pkg:install({}, function(success, err)
        vim.schedule(function()
          if not success then
            return vim.notify(
              "Couldn't install tree-sitter-cli with Mason: "
                .. tostring(err)
                .. "\nInstall it yourself (see docs/02) or check :MasonLog and :checkhealth core",
              vim.log.levels.ERROR
            )
          end
          install_parsers()
        end)
      end)
    end)
  end)
end

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      local languages = require("languages")

      -- On a fresh install <data>/site doesn't exist yet. Neovim then leaves it off
      -- 'runtimepath', and its runtime-file cache skips folders that don't exist, so
      -- parsers built in this session would stay invisible until a restart. Create the
      -- folders first and pass install_dir, which makes nvim-treesitter add it to rtp.
      local site = vim.fn.stdpath("data") .. "/site"
      vim.fn.mkdir(site .. "/parser", "p")
      vim.fn.mkdir(site .. "/queries", "p")
      require("nvim-treesitter").setup({ install_dir = site })

      -- Windows: the official tree-sitter.exe (Mason's) compiles with MSVC's cl.exe
      -- unless CC says otherwise. Without Visual Studio, point it at gcc (MinGW/MSYS2)
      -- or clang. Child processes inherit CC, like setting it in your profile would.
      if util.is_windows and not vim.env.CC and vim.fn.executable("cl") == 0 then
        for _, cc in ipairs({ "gcc", "clang" }) do
          if vim.fn.executable(cc) == 1 then
            vim.env.CC = cc
            break
          end
        end
      end

      if require("core.settings").treesitter.auto_install then
        if not util.has_executable("cc|gcc|clang|cl|zig") then
          util.notify_once(
            "ts-cc",
            "Treesitter parsers need a C compiler (gcc, clang or zig) and none is on PATH.\n"
              .. "Syntax highlighting falls back to Vim's. See docs/02 and :checkhealth core"
          )
        elseif has_cli() then
          install_parsers()
        else
          install_cli_then_parsers()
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
