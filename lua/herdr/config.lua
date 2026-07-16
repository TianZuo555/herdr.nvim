local M = {}

local defaults = {
  command = "herdr",
  focus_after_send = true,
  clipboard_register = "+",
  notify = true,
  keymaps = {
    group = {
      prefix = "<leader>a",
      name = "Herdr",
    },
    file = "<leader>an",
    selection = "<leader>aa",
    function_ref = "<leader>af",
  },
}

M.options = vim.deepcopy(defaults)

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})
  return M.options
end

return M
