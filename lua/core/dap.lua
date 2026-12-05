-- Helpers for language `dap` functions (see lua/languages/*.lua).
local M = {}

--- A value for a launch configuration's `program` field that builds first.
--- The build runs in the background (the editor stays responsive); on success
--- `resolve(done)` is called and must call `done(path)` with the program to run
--- (or `done(nil)` to cancel). A failed build cancels the debug session.
---@param cmd string[] e.g. { "cargo", "build" }
---@param resolve fun(done: fun(path: string|nil))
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
            vim.notify(
              ("Build failed (%s):\n%s%s"):format(table.concat(cmd, " "), res.stdout or "", res.stderr or ""),
              vim.log.levels.ERROR
            )
            return finish(nil)
          end
          resolve(finish)
        end)
      end)
    end)
  end
end

--- Ask for a path with completion; calls done(path) or done(nil) if cancelled.
function M.ask_path(prompt, default, done)
  vim.ui.input({ prompt = prompt, default = default, completion = "file" }, function(input)
    done(input and input ~= "" and vim.fn.fnamemodify(input, ":p") or nil)
  end)
end

return M
