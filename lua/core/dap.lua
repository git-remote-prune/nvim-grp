-- Helpers for language `dap` functions (see lua/languages/*.lua).
local M = {}

--- A value for a launch configuration's `program` field that builds first.
--- The build runs in the background (the editor stays responsive); on success
--- `resolve(done, result)` is called and must call `done(path)` with the program to run
--- (or `done(nil)` to cancel). `result` is the vim.system() result of the build.
--- A failed build cancels the debug session.
---@param cmd string[] e.g. { "cargo", "build" }
---@param resolve fun(done: fun(path: string|nil), result: vim.SystemCompleted)
function M.build_then(cmd, resolve)
  return function()
    return coroutine.create(function(dap_run_co)
      local dap = require("dap")
      local function finish(path)
        coroutine.resume(dap_run_co, path or dap.ABORT)
      end
      vim.notify("Building: " .. table.concat(cmd, " "))
      vim.system(cmd, { text = true, cwd = vim.fn.getcwd() }, function(res)
        vim.schedule(function()
          if res.code ~= 0 then
            -- Compilers print errors to stderr; some (dotnet) only use stdout
            local output = vim.trim(res.stderr or "") ~= "" and res.stderr or res.stdout or ""
            vim.notify(("Build failed (%s):\n%s"):format(table.concat(cmd, " "), output), vim.log.levels.ERROR)
            return finish(nil)
          end
          resolve(finish, res)
        end)
      end)
    end)
  end
end

--- Executables built by `cargo build --message-format=json-render-diagnostics`,
--- read from its JSON output (bin targets only, no test harnesses).
---@param stdout string
---@return string[]
function M.cargo_executables(stdout)
  local exes = {}
  for _, line in ipairs(vim.split(stdout or "", "\n", { trimempty = true })) do
    local ok, msg = pcall(vim.json.decode, line)
    if
      ok
      and type(msg) == "table"
      and msg.reason == "compiler-artifact"
      and type(msg.executable) == "string"
      and not (msg.profile and msg.profile.test)
      and vim.list_contains(msg.target and msg.target.kind or {}, "bin")
    then
      table.insert(exes, msg.executable)
    end
  end
  return exes
end

--- Ask for a path with completion; calls done(path) or done(nil) if cancelled.
function M.ask_path(prompt, default, done)
  vim.ui.input({ prompt = prompt, default = default, completion = "file" }, function(input)
    done(input and input ~= "" and vim.fn.fnamemodify(input, ":p") or nil)
  end)
end

return M
