local config = require("herdr.config")

local M = {}

function M.check()
  vim.health.start("herdr.nvim")

  if vim.fn.has("nvim-0.10") == 1 then
    vim.health.ok("Neovim 0.10 or newer")
  else
    vim.health.error("Neovim 0.10 or newer is required")
  end

  if vim.fn.executable(config.options.command) == 1 then
    vim.health.ok(string.format("Herdr executable found: %s", config.options.command))
  else
    vim.health.error(string.format("Herdr executable not found: %s", config.options.command))
    return
  end

  if vim.env.HERDR_ENV ~= "1" then
    vim.health.info("Neovim is not currently running inside Herdr; references will use the clipboard fallback")
    return
  end

  local workspace_id = vim.env.HERDR_WORKSPACE_ID
  local tab_id = vim.env.HERDR_TAB_ID
  local pane_id = vim.env.HERDR_PANE_ID
  if not workspace_id or not tab_id or not pane_id then
    vim.health.error("Herdr environment is missing workspace, tab, or pane IDs")
    return
  end

  vim.health.ok(string.format("Herdr context: workspace %s, tab %s, pane %s", workspace_id, tab_id, pane_id))

  local result = vim.system(
    { config.options.command, "pane", "list", "--workspace", workspace_id },
    { text = true }
  ):wait(3000)
  if result.code ~= 0 then
    vim.health.error("Could not query Herdr panes: " .. vim.trim(result.stderr or "unknown error"))
    return
  end

  local ok, payload = pcall(vim.json.decode, result.stdout or "")
  local panes = ok and type(payload) == "table" and payload.result and payload.result.panes
  if type(panes) ~= "table" then
    vim.health.error("Herdr returned an unreadable pane list")
    return
  end

  local agents = 0
  for _, pane in ipairs(panes) do
    if pane.workspace_id == workspace_id and pane.pane_id ~= pane_id and pane.agent and pane.agent ~= "" then
      agents = agents + 1
    end
  end

  if agents > 0 then
    vim.health.ok(string.format("Found %d agent pane(s) in the current workspace", agents))
  else
    vim.health.warn("No agent pane found in the current Herdr workspace; references will use the clipboard fallback")
  end
end

return M
