-- Test fixture: a user layer exercising every extension point.
return {
  theme = {
    name = "catppuccin",
    variant = "frappe",
    per_language = { rust = "kanagawa-dragon" },
  },
  options = { relativenumber = false },
  languages = {
    enabled = "all",
    extra = { "nosuchlanguage" }, -- reported as a problem
    disabled = { "java" },
  },
  tools = { auto_install = false }, -- CI has no network-installed tools
  treesitter = { auto_install = false },
  formatonsave = true, -- typo on purpose: must be reported
}
