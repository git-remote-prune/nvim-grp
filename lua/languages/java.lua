-- Java: jdtls (Eclipse JDT language server) via nvim-jdtls, google-java-format,
-- and the Java debugger (java-debug-adapter + java-test bundles from Mason).
-- jdtls is NOT started by lspconfig: nvim-jdtls starts one server per project
-- from the setup() hook below, because jdtls needs a per-project workspace dir.
-- Requires a JDK 17+ on PATH (JAVA_HOME set is recommended).
local mason_packages = vim.fn.stdpath("data") .. "/mason/packages"

-- Jars that jdtls loads to enable debugging and running tests
local function debug_bundles()
  local bundles = {}
  for _, pattern in ipairs({
    mason_packages .. "/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar",
    mason_packages .. "/java-test/extension/server/*.jar",
  }) do
    vim.list_extend(bundles, vim.fn.glob(pattern, false, true))
  end
  return bundles
end

return {
  filetypes = { "java" },
  requires = { "java" }, -- must be on PATH for Mason to install the tools
  options = { tabstop = 4, shiftwidth = 4, softtabstop = 4, expandtab = true },
  treesitter = { "java" },

  servers = {}, -- handled by setup() below

  formatters = { "google-java-format" },
  linters = {},

  tools = { "jdtls", "google-java-format", "java-debug-adapter", "java-test" },

  plugins = {
    { "mfussenegger/nvim-jdtls" },
  },

  setup = function(buf)
    require("lazy").load({ plugins = { "nvim-jdtls", "nvim-dap" } })
    local ok, jdtls = pcall(require, "jdtls")
    if not ok then
      return
    end

    if not require("core.util").executable("jdtls") then
      return -- not installed yet; core/tools.lua re-runs this after Mason installs it
    end

    local root = vim.fs.root(buf, { "gradlew", "mvnw", "pom.xml", "build.gradle", "build.gradle.kts", ".git" })
    if not root then
      return
    end

    -- One workspace per project; the path hash keeps same-named projects apart
    local workspace = vim.fs.basename(root) .. "-" .. vim.fn.sha256(root):sub(1, 8)
    jdtls.start_or_attach({
      cmd = { "jdtls", "-data", vim.fn.stdpath("cache") .. "/jdtls/" .. workspace },
      root_dir = root,
      init_options = { bundles = debug_bundles() },
      on_attach = function()
        -- Registers the Java debug adapter and finds the project's main classes
        jdtls.setup_dap({ hotcodereplace = "auto" })
        require("jdtls.dap").setup_dap_main_class_configs()
      end,
    })
  end,
}
