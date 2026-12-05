-- Debugger core (nvim-dap + dap-ui). Prefix: <leader>d
-- Loads only when one of the keys is pressed. Language adapters live in
-- their language file (e.g. nvim-dap-go in lua/languages/go.lua).
return {
  {
    "mfussenegger/nvim-dap",
    config = function()
      -- Let each language register its debug adapter (see lua/languages/*.lua, key `dap`)
      require("languages").dap_setup()
    end,
    keys = {
      {
        "<leader>db",
        function()
          require("dap").toggle_breakpoint()
        end,
        desc = "Toggle breakpoint",
      },
      {
        "<leader>dc",
        function()
          require("dap").continue()
        end,
        desc = "Continue / start",
      },
      {
        "<leader>di",
        function()
          require("dap").step_into()
        end,
        desc = "Step into",
      },
      {
        "<leader>do",
        function()
          require("dap").step_over()
        end,
        desc = "Step over",
      },
      {
        "<leader>dO",
        function()
          require("dap").step_out()
        end,
        desc = "Step out",
      },
      {
        "<leader>dr",
        function()
          require("dap").repl.open()
        end,
        desc = "Open REPL",
      },
      {
        "<leader>dq",
        function()
          require("dap").terminate()
        end,
        desc = "Terminate",
      },
    },
    dependencies = {
      {
        "rcarriga/nvim-dap-ui",
        dependencies = { "nvim-neotest/nvim-nio" },
        opts = {},
        config = function(_, opts)
          local dap, dapui = require("dap"), require("dapui")
          dapui.setup(opts)
          dap.listeners.after.event_initialized["UserDapUI"] = function()
            dapui.open()
          end
          dap.listeners.before.event_terminated["UserDapUI"] = function()
            dapui.close()
          end
          dap.listeners.before.event_exited["UserDapUI"] = function()
            dapui.close()
          end
        end,
      },
    },
  },
}
