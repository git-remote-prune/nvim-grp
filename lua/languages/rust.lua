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

  -- Debugging: <leader>dc builds with cargo (in the background), then asks for the binary.
  dap = function()
    local dap = require("dap")
    dap.adapters.codelldb = {
      type = "server",
      port = "${port}",
      executable = { command = vim.fn.exepath("codelldb"), args = { "--port", "${port}" } },
    }
    dap.configurations.rust = {
      {
        name = "Launch (cargo build first)",
        type = "codelldb",
        request = "launch",
        program = require("core.dap").build_then({ "cargo", "build" }, function(done)
          require("core.dap").ask_path("Path to executable: ", vim.fn.getcwd() .. "/target/debug/", done)
        end),
        cwd = "${workspaceFolder}",
        stopOnEntry = false,
      },
    }
  end,
}
