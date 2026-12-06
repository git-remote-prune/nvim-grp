-- C#: csharp-language-server (LSP, installed via Mason) and csharpier (format).
-- Requires the .NET SDK on PATH (https://dotnet.microsoft.com/download).
-- The server executable name must match the Mason package. If `:checkhealth vim.lsp`
-- says it isn't executable, check the binary name in :Mason and change `cmd` below.
return {
  filetypes = { "cs" },
  requires = { "dotnet" }, -- must be on PATH for Mason to install the tools
  options = { tabstop = 4, shiftwidth = 4, softtabstop = 4, expandtab = true },
  treesitter = { "c_sharp" },
  -- csharp-ls sends semantic highlighting only after the whole solution has loaded
  -- (seconds on big projects), and then recolours the buffer. Its colours add little over
  -- treesitter, so keep treesitter's. Set `semantic_tokens = true` in
  -- lua/user/languages/csharp.lua to get them back.
  semantic_tokens = false,

  servers = {
    csharp_language_server = {
      config = {
        cmd = { "csharp-ls" },
        filetypes = { "cs" },
        -- root_markers only match exact file names (no globs), so use a function
        -- to find the nearest *.sln / *.csproj; fall back to .git.
        root_dir = function(buf, on_dir)
          local root = vim.fs.root(buf, function(name)
            return name:match("%.sln$") ~= nil or name:match("%.slnx$") ~= nil
          end) or vim.fs.root(buf, function(name)
            return name:match("%.csproj$") ~= nil
          end) or vim.fs.root(buf, ".git")
          if root then
            on_dir(root)
          end
        end,
      },
    },
  },

  formatters = { "csharpier" },
  linters = {},

  tools = { "csharp-language-server", "csharpier", "netcoredbg" },

  -- Debugging: <leader>dc builds with dotnet (in the background), then runs the newest
  -- project's app host (Winlight.exe / ./App), falling back to its .dll
  dap = function()
    local dap = require("dap")
    -- Use the real binary inside Mason's package, not the bin/ shim: on Windows that's a
    -- netcoredbg.cmd batch wrapper, and cmd.exe does not pass DAP's stdin/stdout
    -- through reliably, so the adapter never answers.
    local bin = require("core.util").is_windows and "netcoredbg.exe" or "netcoredbg"
    local exe = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", "netcoredbg", "netcoredbg", bin)
    if vim.fn.filereadable(exe) == 0 then
      exe = require("core.util").exepath("netcoredbg") or ""
    end
    dap.adapters.coreclr = {
      type = "executable",
      command = exe,
      args = { "--interpreter=vscode" },
      -- Run from the program's folder (as when the .exe is started directly) unless a config sets cwd
      enrich_config = function(config, on_config)
        if not config.cwd and type(config.program) == "string" then
          config = vim.deepcopy(config)
          config.cwd = vim.fn.fnamemodify(config.program, ":h")
        end
        on_config(config)
      end,
    }
    dap.configurations.cs = {
      {
        type = "coreclr",
        name = "Launch (dotnet build first)",
        request = "launch",
        -- Builds in the background, then runs the most recently built project dll.
        program = require("core.dap").build_then({ "dotnet", "build" }, function(done)
          -- dotnet puts the dll in bin/Debug/<tfm>/ (e.g. net10.0/), and projects can live in
          -- subfolders with output under bin/x64/Debug or bin/Debug, so search each project's
          -- bin/ recursively and take the newest dll (skipping test projects).
          local best, best_time = nil, 0
          for _, csproj in ipairs(vim.fn.glob("**/*.csproj", false, true)) do
            local name = vim.fn.fnamemodify(csproj, ":t:r")
            if not name:match("[Tt]ests?$") and not csproj:match("[/\\]obj[/\\]") then
              local dir = vim.fn.fnamemodify(csproj, ":h")
              for _, dll in ipairs(vim.fn.glob(dir .. "/bin/**/" .. name .. ".dll", false, true)) do
                local t = vim.fn.getftime(dll)
                if t > best_time then
                  best, best_time = dll, t
                end
              end
            end
          end
          if best then
            -- Prefer the app host next to the dll. netcoredbg runs a .dll as `dotnet x.dll`,
            -- which fails for self-contained apps (WinUI, anything with a RuntimeIdentifier)
            -- and gives desktop apps dotnet.exe as their process, so resources aren't found.
            local apphost = best:gsub("%.dll$", require("core.util").is_windows and ".exe" or "")
            if vim.fn.executable(apphost) == 1 then
              best = apphost
            end
            return done(vim.fn.fnamemodify(best, ":p"))
          end
          require("core.dap").ask_path("Path to dll: ", vim.fn.getcwd() .. "/", done)
        end),
        stopAtEntry = false,
      },
    }
  end,
}
