-- File explorer. Toggle with <leader>e. Needs a Nerd Font for icons.
return {
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    cmd = "Neotree",
    keys = {
      { "<leader>e", "<cmd>Neotree toggle<cr>", desc = "File explorer" },
    },
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    opts = function()
      -- WSL + project on a Windows drive (/mnt/c, /mnt/d): every refresh runs a
      -- whole-repo `git status --ignored`, which takes 30s+ there on a large repo, and
      -- they pile up and starve file reads and the LSP. File watching doesn't work
      -- reliably across that bridge either. Turn both off there.
      local util = require("core.util")
      local slow = util.on_windows_drive()
      if slow then
        util.notify_once(
          "neo-tree-wsl",
          (
            "%s is on a Windows drive: the explorer's git status and file watching are off "
            .. "(git is 10-100x slower there from WSL). For full speed, keep projects in the "
            .. "WSL filesystem, e.g. ~/src. See docs/02 (WSL)."
          ):format(vim.uv.cwd())
        )
      end
      return {
        enable_git_status = not slow,
        filesystem = {
          follow_current_file = { enabled = true },
          filtered_items = { visible = true, hide_gitignored = not slow },
          use_libuv_file_watcher = not slow,
        },
      }
    end,
  },
}
