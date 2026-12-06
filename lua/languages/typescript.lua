-- TypeScript + JavaScript (incl. JSX/TSX): ts_ls, prettier (format), eslint_d (lint), js-debug (debug).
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

  tools = { "typescript-language-server", "prettier", "eslint_d", "js-debug-adapter" },

  -- Debugging (<leader>dc) with js-debug, the VS Code JavaScript debugger:
  --   npm script        runs a package.json script (e.g. `dev`) under the Node debugger,
  --                     with its output in a terminal split
  --   Chrome / Edge     opens the app in the browser and debugs the frontend (React) code;
  --                     start the dev server first (the npm script config, or a terminal)
  --   current file      runs this file with Node (Node 22.18+ runs .ts files directly)
  --   attach            attaches to a running `node --inspect` process
  dap = function()
    local dap = require("dap")
    local helpers = require("core.dap")

    local server = vim.fs.joinpath(
      vim.fn.stdpath("data"),
      "mason",
      "packages",
      "js-debug-adapter",
      "js-debug",
      "src",
      "dapDebugServer.js"
    )
    for _, type in ipairs({ "pwa-node", "pwa-chrome", "pwa-msedge" }) do
      dap.adapters[type] = helpers.server_adapter("node", { server, "${port}", "127.0.0.1" })
    end

    -- Folder of the nearest package.json (the project), else the working directory
    local function project_root()
      return vim.fs.root(0, "package.json") or vim.fn.getcwd()
    end

    local function npm_scripts()
      local path = vim.fs.joinpath(project_root(), "package.json")
      local ok, pkg = pcall(function()
        return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
      end)
      local scripts = ok and type(pkg) == "table" and type(pkg.scripts) == "table" and vim.tbl_keys(pkg.scripts) or {}
      table.sort(scripts, function(a, b)
        -- the usual "start the app" scripts first
        local rank = { dev = 1, start = 2, serve = 3 }
        return (rank[a] or 9) < (rank[b] or 9) or ((rank[a] or 9) == (rank[b] or 9) and a < b)
      end)
      return scripts
    end

    local function browser(type, name)
      return {
        type = type,
        request = "launch",
        name = "Debug in " .. name .. " (start the dev server first)",
        url = helpers.prompt(function(done)
          vim.ui.input({ prompt = "App URL: ", default = "http://localhost:5173" }, function(url)
            done(url ~= "" and url or nil)
          end)
        end),
        webRoot = project_root,
        sourceMaps = true,
      }
    end

    local configs = {
      {
        type = "pwa-node",
        request = "launch",
        name = "Run npm script (e.g. dev)",
        runtimeExecutable = "npm",
        runtimeArgs = helpers.prompt(function(done)
          local scripts = npm_scripts()
          if #scripts == 0 then
            vim.notify("No scripts in " .. project_root() .. "/package.json", vim.log.levels.WARN)
            return done(nil)
          end
          vim.ui.select(scripts, { prompt = "npm run" }, function(script)
            done(script and { "run", script } or nil)
          end)
        end),
        cwd = project_root,
        console = "integratedTerminal",
        skipFiles = { "<node_internals>/**", "**/node_modules/**" },
      },
      browser("pwa-chrome", "Chrome"),
      browser("pwa-msedge", "Edge"),
      {
        type = "pwa-node",
        request = "launch",
        name = "Run current file (node)",
        program = "${file}",
        cwd = project_root,
        console = "integratedTerminal",
        skipFiles = { "<node_internals>/**" },
      },
      {
        type = "pwa-node",
        request = "attach",
        name = "Attach to node process",
        processId = function()
          return require("dap.utils").pick_process()
        end,
        cwd = project_root,
      },
    }
    for _, ft in ipairs({ "typescript", "typescriptreact", "javascript", "javascriptreact" }) do
      dap.configurations[ft] = configs
    end
  end,
}
