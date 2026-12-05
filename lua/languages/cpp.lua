-- C and C++: clangd (LSP, includes clang-tidy diagnostics), clang-format, codelldb (debug).
-- clangd works best with a compile_commands.json in the project root
-- (CMake: -DCMAKE_EXPORT_COMPILE_COMMANDS=ON).
return {
  filetypes = { "c", "cpp", "objc", "objcpp" },
  requires = {}, -- clangd and clang-format are prebuilt binaries
  options = { tabstop = 4, shiftwidth = 4, softtabstop = 4, expandtab = true },
  treesitter = { "c", "cpp" },

  servers = {
    clangd = {
      config = {
        cmd = { "clangd", "--background-index", "--clang-tidy", "--header-insertion=iwyu" },
      },
    },
  },

  formatters = { "clang-format" },
  linters = {},

  tools = { "clangd", "clang-format", "codelldb" },

  -- Debugging: <leader>dc asks for the built executable (build it first with your build system)
  dap = function()
    local dap = require("dap")
    dap.adapters.codelldb = dap.adapters.codelldb
      or {
        type = "server",
        port = "${port}",
        executable = { command = vim.fn.exepath("codelldb"), args = { "--port", "${port}" } },
      }
    local config = {
      {
        name = "Launch executable",
        type = "codelldb",
        request = "launch",
        program = function()
          return coroutine.create(function(dap_run_co)
            require("core.dap").ask_path("Path to executable: ", vim.fn.getcwd() .. "/", function(path)
              coroutine.resume(dap_run_co, path or dap.ABORT)
            end)
          end)
        end,
        cwd = "${workspaceFolder}",
        stopOnEntry = false,
      },
    }
    dap.configurations.c = config
    dap.configurations.cpp = config
  end,
}
