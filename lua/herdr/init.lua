local config = require("herdr.config")
local references = require("herdr.references")
local transport = require("herdr.transport")

local M = {}

local function set_keymap(modes, lhs, callback, desc)
  if lhs and lhs ~= false then
    vim.keymap.set(modes, lhs, callback, { desc = desc })
  end
end

local function register_keymaps()
  local keymaps = config.options.keymaps
  if keymaps == false then
    return
  end

  local group = keymaps.group
  if group and group ~= false then
    local ok, which_key = pcall(require, "which-key")
    if ok then
      which_key.add({
        {
          group.prefix,
          group = group.name,
          icon = group.icon,
          mode = { "n", "x" },
        },
      })
    end
  end

  set_keymap({ "n", "x" }, keymaps.file, M.share_file, "Share File Reference")
  set_keymap("x", keymaps.selection, M.share_selection, "Share Selection Reference")
  set_keymap({ "n", "x" }, keymaps.function_ref, M.share_function, "Share Function Reference")
end

function M.setup(opts)
  config.setup(opts)
  register_keymaps()
end

function M.send_or_copy(text, opts)
  transport.send_or_copy(text, opts)
end

function M.share_file()
  M.send_or_copy(references.current_file(), { label = "file reference" })
end

function M.share_selection()
  M.send_or_copy(references.visual_reference(), { label = "selection reference" })
end

function M.share_function()
  local reference, label = references.function_reference()
  M.send_or_copy(reference, { label = label })
end

return M
