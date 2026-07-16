local M = {}

function M.current_file()
  local bufnr = vim.api.nvim_get_current_buf()
  local tabpage = vim.api.nvim_get_current_tabpage()

  local ok, lifecycle = pcall(require, "codediff.ui.lifecycle")
  if ok then
    local session = lifecycle.get_session(tabpage)
    if session then
      if bufnr == session.modified_bufnr and session.modified_path and session.modified_path ~= "" then
        return session.modified_path
      end
      if bufnr == session.original_bufnr and session.original_path and session.original_path ~= "" then
        return session.original_path
      end
      if bufnr == session.result_bufnr and session.modified_path and session.modified_path ~= "" then
        return session.modified_path
      end
    end
  end

  local path = vim.fn.expand("%:.")
  if path == "" then
    return "[No Name]"
  end
  return path
end

local function format_ref(path, start_line, end_line, name)
  local ref = string.format("%s:%d-%d", path, start_line, end_line)
  if name and name ~= "" then
    ref = string.format("%s (function: %s)", ref, name)
  end
  return ref
end

function M.visual_reference()
  local start_line = vim.fn.line("v")
  local end_line = vim.fn.line(".")
  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end
  return format_ref(M.current_file(), start_line, end_line)
end

local function node_text(bufnr, node)
  if not node then
    return nil
  end

  local ok, text = pcall(vim.treesitter.get_node_text, node, bufnr)
  if ok and text and text ~= "" then
    return text
  end
end

local function find_function_reference()
  local bufnr = vim.api.nvim_get_current_buf()
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = bufnr })
  if not ok or not node then
    return nil
  end

  local function_like_types = {
    function_declaration = true,
    function_definition = true,
    function_item = true,
    function_statement = true,
    func_literal = true,
    func_definition = true,
    function_expression = true,
    method_declaration = true,
    method_definition = true,
    method_spec = true,
    arrow_function = true,
    lexical_declaration = true,
    variable_declarator = true,
    assignment_expression = true,
    pair = true,
    field_definition = true,
  }
  local name_fields = { "name", "declarator", "key", "property", "left" }
  local identifier_types = {
    identifier = true,
    property_identifier = true,
    field_identifier = true,
    type_identifier = true,
  }

  while node do
    if function_like_types[node:type()] then
      local name

      for _, field in ipairs(name_fields) do
        name = node_text(bufnr, node:field(field)[1])
        if name then
          break
        end
      end

      if not name then
        for child in node:iter_children() do
          if identifier_types[child:type()] then
            name = node_text(bufnr, child)
            if name then
              break
            end
          end
        end
      end

      local start_row, _, end_row = node:range()
      return {
        name = name,
        start_line = start_row + 1,
        end_line = end_row + 1,
      }
    end

    node = node:parent()
  end
end

function M.function_reference()
  local function_ref = find_function_reference()
  if function_ref then
    return format_ref(M.current_file(), function_ref.start_line, function_ref.end_line, function_ref.name),
      function_ref.name and "function reference" or "symbol reference"
  end

  local line = vim.api.nvim_win_get_cursor(0)[1]
  return format_ref(M.current_file(), line, line), "file reference"
end

return M
