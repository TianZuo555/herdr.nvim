local notifications = {}
vim.notify = function(message, level)
  table.insert(notifications, { message = message, level = level })
end

local function set_context(enabled)
  vim.env.HERDR_ENV = enabled and "1" or nil
  vim.env.HERDR_WORKSPACE_ID = enabled and "w1" or nil
  vim.env.HERDR_TAB_ID = enabled and "w1:t1" or nil
  vim.env.HERDR_PANE_ID = enabled and "w1:p1" or nil
end

local config = require("herdr.config")
local transport = require("herdr.transport")

-- Outside Herdr, references retain the clipboard behavior.
config.setup({ command = "printf", clipboard_register = '"' })
set_context(false)
transport.send_or_copy("lua/test.lua", { label = "file reference" })
assert(vim.fn.getreg('"') == "lua/test.lua")
assert(notifications[#notifications].message:match("Copied file reference"))

-- Inside Herdr, select an agent in the same workspace (even in another tab), send without Enter, then focus it.
set_context(true)
local calls = {}
vim.system = function(args, _, callback)
  table.insert(calls, args)
  if args[3] == "list" then
    callback({
      code = 0,
      stdout = vim.json.encode({
        result = {
          panes = {
            { pane_id = "w1:p1", tab_id = "w1:t1", workspace_id = "w1" },
            { pane_id = "w1:p2", tab_id = "w1:t2", workspace_id = "w1", agent = "pi", agent_status = "idle" },
            { pane_id = "w2:p1", tab_id = "w2:t1", workspace_id = "w2", agent = "codex", agent_status = "idle" },
          },
        },
      }),
    })
  else
    callback({ code = 0, stdout = "" })
  end
end

transport.send_or_copy("lua/test.lua:4-8", { label = "selection reference" })
assert(vim.wait(500, function()
  return #calls == 3
end))
assert(vim.deep_equal(calls[1], { "printf", "pane", "list", "--workspace", "w1" }))
assert(vim.deep_equal(calls[2], { "printf", "pane", "send-text", "w1:p2", "lua/test.lua:4-8" }))
assert(vim.deep_equal(calls[3], { "printf", "agent", "focus", "w1:p2" }))

-- Focus can be disabled while retaining delivery.
config.setup({ command = "printf", focus_after_send = false })
calls = {}
transport.send_or_copy("README.md", { label = "file reference" })
assert(vim.wait(500, function()
  return #calls == 2
end))
assert(calls[2][2] == "pane" and calls[2][3] == "send-text")

-- Public setup installs the documented mappings.
set_context(false)
local herdr = require("herdr")
herdr.setup({ command = "printf", keymaps = { group = false } })
assert(vim.fn.maparg("<leader>an", "n") ~= "")
assert(vim.fn.maparg("<leader>aa", "x") ~= "")
assert(vim.fn.maparg("<leader>af", "n") ~= "")

print("herdr.nvim tests passed")
vim.cmd.cquit(0)
