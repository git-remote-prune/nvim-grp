-- Rust: rust-analyzer (LSP, clippy on save), rustfmt (format), codelldb (debug).
-- Requires rustup/cargo on PATH (https://rustup.rs). rustfmt comes with rustup.
return {
  filetypes = { "rust" },
  requires = { "cargo" }, -- must be on PATH for Mason to install the tools
  options = { tabstop = 4, shiftwidth = 4, softtabstop = 4, expandtab = true },
  treesitter = { "rust", "toml" },

  servers = {
    rust_analyzer = {
      config = {
        settings = {
          ["rust-analyzer"] = {
            checkOnSave = true,
            check = { command = "clippy" },
            cargo = { allFeatures = true },
            inlayHints = { bindingModeHints = { enable = false } },
          },
        },
      },
    },
  },

  formatters = { "rustfmt" },
  linters = {},

  tools = { "rust-analyzer", "codelldb" },

  -- :checkhealth core. On Windows, the default (MSVC) toolchain links with Microsoft's
  -- link.exe from the Visual Studio C++ build tools. Without them cargo silently uses any
  -- other link.exe on PATH (e.g. MSYS2/Git's coreutils `link`) and every build fails.
  -- The GNU toolchain needs no Visual Studio: it ships its own MinGW linker.
  -- Linux and macOS link with the system cc (gcc/clang) and need no check.
  health = function(h)
    if not require("core.util").is_windows or vim.fn.executable("rustup") == 0 then
      return
    end
    -- stdout of a command, "" if it fails or times out (wait() may return nil)
    local function output(cmd)
      local ok, res = pcall(function()
        return vim.system(cmd, { text = true }):wait(5000)
      end)
      return ok and type(res) == "table" and vim.trim(res.stdout or "") or ""
    end
    local toolchain = output({ "rustup", "show", "active-toolchain" })
    if not toolchain:find("msvc", 1, true) then
      return
    end
    local vswhere = vim.fs.joinpath(
      os.getenv("ProgramFiles(x86)") or "C:/Program Files (x86)",
      "Microsoft Visual Studio/Installer/vswhere.exe"
    )
    local found = vim.fn.executable(vswhere) == 1
      and output({
          vswhere,
          "-products",
          "*",
          "-requires",
          "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
          "-property",
          "installationPath",
        })
        ~= ""
    if found then
      h.ok("MSVC C++ build tools found (linker for " .. toolchain:match("^%S+") .. ")")
    else
      h.error("toolchain " .. toolchain:match("^%S+") .. " needs the MSVC C++ build tools; cargo can't link", {
        "Use the GNU toolchain (no Visual Studio needed, it ships its own linker):",
        "  rustup default stable-x86_64-pc-windows-gnu",
        "or install the Visual Studio C++ build tools:",
        '  winget install Microsoft.VisualStudio.2022.BuildTools --override "--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --passive"',
      })
    end
  end,

  -- Debugging: <leader>dc builds with cargo (in the background), then runs the built binary.
  dap = function()
    local dap = require("dap")
    local helpers = require("core.dap")
    dap.adapters.codelldb = helpers.server_adapter(helpers.codelldb(), { "--port", "${port}" })
    dap.configurations.rust = {
      {
        name = "Launch (cargo build first)",
        type = "codelldb",
        request = "launch",
        -- Builds in the background, then runs the binary cargo built (asks when the
        -- workspace has several, and for a path when none was found).
        program = require("core.dap").build_then(
          { "cargo", "build", "--message-format=json-render-diagnostics" },
          function(done, res)
            local exes = require("core.dap").cargo_executables(res.stdout)
            if #exes == 1 then
              return done(exes[1])
            elseif #exes > 1 then
              return vim.ui.select(exes, { prompt = "Binary to debug" }, done)
            end
            require("core.dap").ask_path("Path to executable: ", vim.fn.getcwd() .. "/target/debug/", done)
          end
        ),
        cwd = "${workspaceFolder}",
        stopOnEntry = false,
      },
    }
  end,
}
