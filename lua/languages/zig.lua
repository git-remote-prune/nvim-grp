-- Zig: zls (LSP) and zig fmt (format).
-- Requires the zig binary on PATH (https://ziglang.org/download). zls must match its version.
return {
  filetypes = { "zig", "zir" },
  requires = { "zig" }, -- must be on PATH for Mason to install the tools
  options = { tabstop = 4, shiftwidth = 4, softtabstop = 4, expandtab = true },
  treesitter = { "zig" },

  servers = {
    zls = {},
  },

  formatters = { "zigfmt" },
  linters = {},

  tools = { "zls" },
}
