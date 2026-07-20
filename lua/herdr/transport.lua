local config = require("herdr.config")

local M = {}

local function notify(message, level)
  if config.options.notify then
    vim.notify(message, level, { title = "herdr.nvim" })
  end
end

local function copy_to_clipboard(text, label, reason)
  vim.fn.setreg(config.options.clipboard_register, text)

  if reason then
    notify(string.format("%s; copied %s instead: %s", reason, label, text), vim.log.levels.WARN)
    return
  end

  notify(string.format("Copied %s: %s", label, text))
end

local function herdr_context()
  if vim.env.HERDR_ENV ~= "1" or vim.fn.executable(config.options.command) ~= 1 then
    return nil
  end

  local context = {
    pane_id = vim.env.HERDR_PANE_ID,
    tab_id = vim.env.HERDR_TAB_ID,
    workspace_id = vim.env.HERDR_WORKSPACE_ID,
  }

  if not context.pane_id or not context.tab_id or not context.workspace_id then
    return nil
  end

  return context
end

local function agent_panes(payload, context)
  local ok, decoded = pcall(vim.json.decode, payload)
  if not ok or type(decoded) ~= "table" then
    return nil
  end

  local panes = decoded.result and decoded.result.panes
  if type(panes) ~= "table" then
    return nil
  end

  local matches = {}
  for _, pane in ipairs(panes) do
    if
      pane.workspace_id == context.workspace_id
      and pane.pane_id ~= context.pane_id
      and type(pane.agent) == "string"
      and pane.agent ~= ""
    then
      table.insert(matches, pane)
    end
  end

  return matches
end

local function focus_pane(pane, label)
  if not config.options.focus_after_send then
    notify(string.format("Sent %s to %s (%s)", label, pane.agent, pane.pane_id))
    return
  end

  local ok = pcall(
    vim.system,
    { config.options.command, "agent", "focus", pane.pane_id },
    { text = true },
    function(result)
      vim.schedule(function()
        if result.code == 0 then
          notify(string.format("Sent %s to %s (%s)", label, pane.agent, pane.pane_id))
          return
        end

        notify(
          string.format("Sent %s to %s, but could not focus its pane", label, pane.agent),
          vim.log.levels.WARN
        )
      end)
    end
  )

  if not ok then
    notify(string.format("Sent %s to %s, but could not start the focus command", label, pane.agent), vim.log.levels.WARN)
  end
end

local function send_to_pane(pane, text, label, fallback)
  local ok = pcall(
    vim.system,
    { config.options.command, "pane", "send-text", pane.pane_id, text },
    { text = true },
    function(result)
      vim.schedule(function()
        if result.code == 0 then
          focus_pane(pane, label)
          return
        end

        local detail = vim.trim(result.stderr or "")
        local reason = "Could not send to the Herdr agent"
        if detail ~= "" then
          reason = string.format("%s: %s", reason, detail)
        end
        fallback(reason)
      end)
    end
  )

  if not ok then
    fallback("Could not start the Herdr command")
  end
end

function M.send_or_copy(text, opts)
  opts = opts or {}
  local label = opts.label or "reference"
  local context = herdr_context()

  local function fallback(reason)
    copy_to_clipboard(text, label, reason)
  end

  if not context then
    fallback()
    return
  end

  local ok = pcall(
    vim.system,
    { config.options.command, "pane", "list", "--workspace", context.workspace_id },
    { text = true },
    function(result)
      vim.schedule(function()
        if result.code ~= 0 then
          fallback("Could not inspect Herdr panes")
          return
        end

        local panes = agent_panes(result.stdout or "", context)
        if not panes then
          fallback("Could not read the Herdr pane list")
          return
        end

        if #panes == 0 then
          fallback()
          return
        end

        if #panes == 1 then
          send_to_pane(panes[1], text, label, fallback)
          return
        end

        vim.ui.select(panes, {
          prompt = "Send reference to Herdr agent:",
          format_item = function(pane)
            return string.format(
              "%s (%s, tab %s, %s)",
              pane.agent,
              pane.pane_id,
              pane.tab_id,
              pane.agent_status or "unknown"
            )
          end,
        }, function(pane)
          if pane then
            send_to_pane(pane, text, label, fallback)
          else
            fallback()
          end
        end)
      end)
    end
  )

  if not ok then
    fallback("Could not start the Herdr command")
  end
end

return M
