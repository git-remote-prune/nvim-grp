-- Headless test suite. Run with tests/run.sh (it loads tests/bootstrap.lua first,
-- which points the user layer at tests/fixtures/fixture_user).
-- Exits 0 when every test passes, 1 on failures, 2 on timeout.

local failed, passed = 0, 0
local lines = {}

local function log(s)
  table.insert(lines, s)
  io.stdout:write(s .. "\n")
end

local function finish(code)
  -- Also write a file: some platforms drop headless stdout
  vim.fn.writefile(lines, vim.fn.getcwd() .. "/tests/last-run.log")
  vim.cmd("cquit " .. code)
end

-- A hang must fail CI instead of running until the job timeout
local watchdog = vim.uv.new_timer()
watchdog:start(240000, 0, function()
  vim.schedule(function()
    log("TIMEOUT after 240s")
    finish(2)
  end)
end)

local function test(name, fn)
  local ok, err = xpcall(fn, debug.traceback)
  if ok then
    passed = passed + 1
    log("ok    " .. name)
  else
    failed = failed + 1
    log("FAIL  " .. name .. "\n" .. tostring(err))
  end
end

local function eq(actual, expected, what)
  if not vim.deep_equal(actual, expected) then
    error(("%s: expected %s, got %s"):format(what or "value", vim.inspect(expected), vim.inspect(actual)), 2)
  end
end

local function ok(cond, what)
  if not cond then
    error(what or "expected a truthy value", 2)
  end
end

local function contains(list, pattern, what)
  for _, item in ipairs(list) do
    if tostring(item):find(pattern) then
      return
    end
  end
  error(("%s: no entry matches %q in %s"):format(what or "list", pattern, vim.inspect(list)), 2)
end

local tmp = vim.fs.normalize(vim.fn.tempname())
vim.fn.mkdir(tmp, "p")
local function tmpfile(name, content)
  local path = tmp .. "/" .. name
  vim.fn.writefile(vim.split(content or "", "\n"), path)
  return path
end

-- Let scheduled callbacks (theme switches, notifications) run
local function settle()
  vim.wait(150)
end

settle()
local util = require("core.util")
local settings = require("core.settings")
local languages = require("languages")
local themes = require("core.themes")

-- ---------------------------------------------------------------------------
test("startup has no Lua errors", function()
  local msgs = vim.api.nvim_exec2("messages", { output = true }).output
  for _, bad in ipairs({ "E5113", "E5108", "stack traceback", "Error detected", "Error executing" }) do
    ok(not msgs:find(bad, 1, true), "found " .. bad .. " in :messages:\n" .. msgs)
  end
end)

test("user init.lua ran last", function()
  eq(vim.g.fixture_user_init_ran, true)
end)

-- ---------------------------------------------------------------------------
test("merge: dicts merge, lists replace, {} clears lists only", function()
  eq(util.merge({ a = 1, t = { x = 1, y = 2 } }, { t = { y = 3 } }), { a = 1, t = { x = 1, y = 3 } })
  eq(util.merge({ l = { "a", "b" } }, { l = { "c" } }), { l = { "c" } })
  eq(util.merge({ l = { "a" } }, { l = {} }), { l = {} })
  eq(util.merge({ d = { x = 1 } }, { d = {} }), { d = { x = 1 } })
  eq(util.merge({ s = "x" }, { s = "y" }), { s = "y" })
  eq(util.merge(nil, { a = 1 }), { a = 1 })
end)

test("util.executable: finds, misses, caches, clears", function()
  ok(util.executable("git"), "git found")
  ok(util.exepath("git"):find("git"), "exepath returns a path")
  ok(not util.executable("no-such-tool-xyz"), "missing tool")
  util.clear_executable_cache()
  ok(not util.executable("no-such-tool-xyz"), "still missing after clearing the cache")
  if util.is_wsl then
    ok(util.on_windows_drive("/mnt/c/x"), "/mnt/c is a Windows drive in WSL")
  else
    ok(not util.on_windows_drive("/mnt/c/x"), "only WSL has Windows drives")
  end
end)

test("settings: user values applied", function()
  eq(settings.theme.name, "catppuccin")
  eq(settings.tools.auto_install, false)
  eq(vim.o.relativenumber, false, "options.relativenumber")
  eq(settings.ui.border, "rounded", "untouched default")
end)

test("settings: typos are reported", function()
  contains(settings._problems, "formatonsave", "settings problems")
end)

test("settings: renamed keys keep working and are reported", function()
  local migrated, problems = settings._validate(
    { ui = { borders = "single" }, oldtop = true },
    { ["ui.borders"] = "ui.border", ["oldtop"] = "format_on_save" }
  )
  eq(migrated.ui.border, "single", "moved within a table")
  eq(migrated.ui.borders, nil, "old key removed")
  eq(migrated.format_on_save, true, "moved across tables")
  contains(problems, "ui.borders.*renamed", "settings problems")
  eq(#problems, 2, "only the two renames reported: " .. vim.inspect(problems))
end)

-- ---------------------------------------------------------------------------
test("languages: enabled/extra/disabled", function()
  local names = languages.names()
  for _, n in ipairs(languages.available()) do
    if n ~= "java" then
      ok(vim.tbl_contains(names, n), n .. " should be active (enabled = all)")
    end
  end
  ok(not languages.get("java"), "java is disabled")
  contains(languages.problems, "nosuchlanguage", "languages problems")
end)

test("languages: user override merges (lists replace, tables merge)", function()
  local ts = languages.get("typescript")
  eq(ts.formatters, { "biome" })
  eq(ts.linters, {})
  eq(ts.options.tabstop, 8)
  eq(ts.options.shiftwidth, 2, "shiftwidth kept from built-in")
  ok(ts.servers.ts_ls, "built-in server kept")
end)

test("languages: user-only language added, invalid one skipped", function()
  ok(languages.get("fixturelang"), "fixturelang active")
  eq(languages.for_filetype("fixturelang").name, "fixturelang")
  ok(not languages.get("broken"), "broken skipped")
  contains(languages.problems, "broken skipped", "languages problems")
end)

test("languages: renamed keys migrate, unknown keys are reported", function()
  local spec, notes = languages._migrate({ fmt = { "x" } }, { fmt = "formatters" })
  eq(spec.formatters, { "x" })
  eq(spec.fmt, nil)
  contains(notes, "renamed", "migrate notes")
  local err, warnings = languages.check_spec({ filetypes = { "x" }, formaters = {} })
  eq(err, nil)
  contains(warnings, "formaters", "unknown key warning")
end)

test("languages: every built-in file is valid", function()
  for _, n in ipairs(languages.available()) do
    local spec = require("languages." .. n)
    ok(type(spec.filetypes) == "table" and #spec.filetypes > 0, n .. ": filetypes")
    ok(type(spec.tools or {}) == "table", n .. ": tools")
    ok(type(spec.requires) == "table", n .. ": requires (set it, even if {})")
  end
end)

-- The templates in examples/user/ are what users copy into lua/user/. If a shipped
-- change breaks one of them, existing user layers built from them break too.
test("examples/user templates are valid against the current interface", function()
  local dir = util.config_dir .. "/examples/user"
  local user_settings = dofile(dir .. "/settings.lua")
  local _, problems = settings._validate(user_settings)
  eq(problems, {}, "examples/user/settings.lua problems")

  local defaults = require("languages._defaults")
  for _, name in ipairs(util.discover_dir(dir .. "/languages")) do
    local example = dofile(dir .. "/languages/" .. name .. ".lua")
    local builtin = vim.tbl_contains(languages.available(), name) and require("languages." .. name) or {}
    local err, warnings = languages.check_spec(util.merge(util.merge(defaults, builtin), example))
    eq(err, nil, "examples/user/languages/" .. name .. ".lua")
    eq(warnings, {}, "examples/user/languages/" .. name .. ".lua warnings")
  end

  for _, name in ipairs(util.discover_dir(dir .. "/themes")) do
    local t = dofile(dir .. "/themes/" .. name .. ".lua")
    ok(type(t.plugin) == "string" and type(t.colorscheme) == "string", name .. ": plugin and colorscheme")
    ok(not t.default_variant or vim.tbl_contains(t.variants or {}, t.default_variant), name .. ": default_variant")
  end

  for _, name in ipairs(util.discover_dir(dir .. "/plugins")) do
    ok(type(dofile(dir .. "/plugins/" .. name .. ".lua")) == "table", name .. ": returns a spec list")
  end
end)

test("shipped languages use only documented keys", function()
  local defaults = require("languages._defaults")
  for _, n in ipairs(languages.available()) do
    local _, warnings = languages.check_spec(util.merge(defaults, require("languages." .. n)))
    eq(warnings, {}, n)
  end
end)

test("languages: tool lists and filetype maps", function()
  local tools = languages.tools()
  ok(vim.tbl_contains(tools, "gopls"), "gopls in tools")
  ok(not vim.tbl_contains(tools, "jdtls"), "jdtls not in tools (java disabled)")
  eq(languages.formatters_by_ft().typescript, { "biome" })
end)

test("every linter and formatter name exists in nvim-lint / conform", function()
  require("lazy").load({ plugins = { "nvim-lint", "conform.nvim" } })
  local lint, conform = require("lint"), require("conform")
  local bad = {}
  for _, n in ipairs(languages.available()) do
    local spec = require("languages." .. n)
    for _, l in ipairs(spec.linters or {}) do
      if lint.linters[l] == nil then
        table.insert(bad, n .. ": linter " .. l)
      end
    end
    for _, f in ipairs(spec.formatters or {}) do
      if conform.get_formatter_config(f) == nil then
        table.insert(bad, n .. ": formatter " .. f)
      end
    end
  end
  eq(bad, {}, "unknown names")
end)

test("linter conditions filter linters", function()
  local path = tmpfile("lint.go", "package main")
  vim.cmd.edit(path)
  settle()
  -- golangci-lint needs go.mod + the binary; neither here
  eq(languages.linters_for_buf(0), {})
  vim.cmd("bwipeout!")
end)

-- ---------------------------------------------------------------------------
test("themes: resolve forms", function()
  eq((themes.resolve("kanagawa")), "kanagawa-wave")
  eq((themes.resolve("kanagawa-dragon")), "kanagawa-dragon")
  eq((themes.resolve({ name = "tokyonight", variant = "storm" })), "tokyonight-storm")
  eq((themes.resolve("habamax")), "habamax")
  local _, t, v = themes.resolve("catppuccin-latte")
  eq(t.name, "catppuccin")
  eq(v, "latte")
end)

test("themes: user theme override merged", function()
  eq(themes.get("kanagawa").opts.commentStyle, { italic = false })
end)

test("themes: every shipped theme and variant applies", function()
  for _, name in ipairs(themes.names()) do
    local t = themes.get(name)
    for _, v in ipairs(t.variants or { false }) do
      local value = v and { name = name, variant = v } or name
      ok(themes.apply(value), ("apply %s %s"):format(name, tostring(v)))
      local light = vim.tbl_contains(t.light_variants or {}, v)
      eq(vim.o.background, light and "light" or "dark", ("background for %s-%s"):format(name, tostring(v)))
    end
  end
  themes.set_global({ name = "catppuccin", variant = "frappe" })
end)

test("themes: per-language switching and per-window highlights", function()
  vim.cmd.edit(tmpfile("a.rs", "fn main() {}"))
  settle()
  eq(themes.resolve(themes.global), "catppuccin-frappe")
  ok(vim.g.colors_name:find("kanagawa"), "rust buffer uses kanagawa, got " .. tostring(vim.g.colors_name))
  vim.cmd.edit(tmpfile("b.lua", "return 1"))
  settle()
  eq(vim.g.colors_name, "catppuccin-frappe", "lua buffer uses the global theme")
  ok(vim.api.nvim_get_hl_ns({ winid = 0 }) ~= 0, "lua window has its highlight namespace")
  vim.cmd.vsplit(tmpfile("c.ts", "let x = 1"))
  settle()
  eq(vim.api.nvim_get_hl_ns({ winid = 0 }), 0, "ts window has no override")
  eq(vim.bo.tabstop, 8, "ts tabstop from user override")
  vim.cmd("only")
end)

-- ---------------------------------------------------------------------------
test("open a file of every active language without errors", function()
  local samples = {
    bash = "a.sh",
    cpp = "a.cpp",
    csharp = "a.cs",
    go = "a.go",
    json = "a.json",
    lua = "a.lua",
    markdown = "a.md",
    python = "a.py",
    rust = "a.rs",
    sql = "a.sql",
    typescript = "a.ts",
    yaml = "a.yaml",
    zig = "a.zig",
  }
  vim.v.errmsg = ""
  for _, name in ipairs(languages.available()) do
    if languages.get(name) then
      local file = samples[name]
      ok(file, "add a sample file for new language " .. name .. " in tests/run.lua")
      vim.cmd.edit(tmpfile(file, ""))
      settle()
      ok(languages.for_filetype(vim.bo.filetype), ("%s: filetype %q maps to a language"):format(name, vim.bo.filetype))
      eq(languages.for_filetype(vim.bo.filetype).name, name)
      vim.cmd("silent! write")
      settle()
    end
  end
  eq(vim.v.errmsg, "", "v:errmsg")
end)

test("servers are enabled only when installed", function()
  for name in pairs(languages.servers()) do
    local cmd = languages.server_cmd(name)
    if cmd and vim.fn.executable(cmd) == 0 then
      ok(not languages.server_enabled(name), name .. " is not installed and must not be enabled")
    end
  end
end)

-- ---------------------------------------------------------------------------
test("user plugin overrides reach lazy.nvim", function()
  local plugins = require("lazy.core.config").plugins
  ok(plugins["bufferline.nvim"] == nil, "bufferline disabled by user plugin spec")
  ok(plugins["neo-tree.nvim"], "neo-tree present")
end)

test("commands exist", function()
  local cmds = vim.api.nvim_get_commands({})
  for _, c in ipairs({
    "LangStatus",
    "LangInstall",
    "Theme",
    "ThemeFollowToggle",
    "UserConfig",
    "ConfigHealth",
    "FormatToggle",
    "TrimWhitespace",
    "MacroShow",
  }) do
    ok(cmds[c], ":" .. c .. " missing")
  end
end)

test(":checkhealth core runs to completion", function()
  vim.cmd("checkhealth core")
  local buf = vim.api.nvim_get_current_buf()
  local function text()
    return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
  end
  -- Neovim 0.13+ runs checks in the background: wait for the last section (Theme)
  -- or a failure instead of reading the buffer right away.
  vim.wait(60000, function()
    local t = text()
    return t:find("\nTheme", 1) ~= nil or t:find("Failed to run healthcheck", 1, true) ~= nil
  end, 100)
  local text = text()
  ok(not text:find("Failed to run healthcheck", 1, true), text)
  ok(text:find("\nTheme", 1), "health report finished (Theme section present):\n" .. text)
  ok(text:find("Language: lua", 1, true), "per-language section present")
  ok(text:find("formatonsave", 1, true), "settings problem reported")
  vim.cmd("bwipeout!")
end)

test("cargo_executables: bin artifacts only", function()
  local lines = {
    vim.json.encode({ reason = "compiler-artifact", executable = vim.NIL, target = { kind = { "lib" } } }),
    vim.json.encode({
      reason = "compiler-artifact",
      executable = "/t/debug/app",
      profile = { test = false },
      target = { kind = { "bin" } },
    }),
    vim.json.encode({
      reason = "compiler-artifact",
      executable = "/t/debug/deps/app-123",
      profile = { test = true },
      target = { kind = { "bin" } },
    }),
    vim.json.encode({ reason = "build-finished", success = true }),
    "not json",
  }
  eq(require("core.dap").cargo_executables(table.concat(lines, "\n")), { "/t/debug/app" })
end)

test("dap build helper: success resolves, failure aborts", function()
  require("lazy").load({ plugins = { "nvim-dap" } })
  local dap = require("dap")
  local results = {}
  local function run(cmd, key)
    local program = require("core.dap").build_then(cmd, function(done)
      done("/bin/program")
    end)
    coroutine.wrap(function()
      local thread = program()
      coroutine.resume(thread, coroutine.running())
      results[key] = coroutine.yield()
    end)()
  end
  run({ "git", "--version" }, "good")
  run({ "git", "no-such-subcommand" }, "bad")
  vim.wait(20000, function()
    return results.good ~= nil and results.bad ~= nil
  end)
  eq(results.good, "/bin/program")
  eq(results.bad, dap.ABORT)
end)

-- ---------------------------------------------------------------------------
log(("\n%d passed, %d failed"):format(passed, failed))
watchdog:stop()
vim.fn.delete(tmp, "rf")
finish(failed > 0 and 1 or 0)
