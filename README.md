# herdr.nvim

Send Neovim file, selection, and function references directly to coding agents running in the same [Herdr](https://herdr.dev) workspace.

`herdr.nvim` keeps the normal clipboard workflow outside Herdr. Inside Herdr, it discovers an agent pane in the current workspace, types the reference into that pane without submitting it, and focuses the agent so you can continue the prompt. A Herdr workspace is bound to one project checkout, so targets can be in another tab while remaining in the same worktree.

## Features

- Sends relative file paths, visual line ranges, and Tree-sitter function ranges
- Targets only agent panes in Neovim's current Herdr workspace (same project and worktree)
- Focuses the selected agent after delivery
- Uses `vim.ui.select` when a workspace contains multiple agents
- Falls back to the clipboard outside Herdr or when no agent is available
- Supports CodeDiff buffers when `codediff.nvim` is installed
- Includes `:checkhealth herdr`

## Requirements

- Neovim 0.10+
- [Herdr](https://herdr.dev) available as `herdr` in `PATH`
- A clipboard provider for fallback copying

## Installation

### lazy.nvim

```lua
{
  "TianZuo555/herdr.nvim",
  opts = {},
}
```

The default mappings are:

| Mapping | Mode | Action |
| --- | --- | --- |
| `<leader>an` | Normal, Visual | Share the current file reference |
| `<leader>aa` | Visual | Share the selected line range |
| `<leader>af` | Normal, Visual | Share the surrounding function or current line |

## Configuration

```lua
require("herdr").setup({
  command = "herdr",
  focus_after_send = true,
  clipboard_register = "+",
  notify = true,
  keymaps = {
    group = {
      prefix = "<leader>a",
      name = "Herdr",
      -- icon = { icon = "󰚩", color = "cyan" }, -- which-key.nvim
    },
    file = "<leader>an",
    selection = "<leader>aa",
    function_ref = "<leader>af",
  },
})
```

Set a mapping to `false` to disable it. Set `keymaps.group = false` to hide the which-key group, or `keymaps = false` to disable all default mappings.

### Custom keymaps

With lazy.nvim, override the built-in mappings through `opts.keymaps`:

```lua
{
  "TianZuo555/herdr.nvim",
  opts = {
    keymaps = {
      group = {
        prefix = "<leader>h",
        name = "Herdr",
      },
      file = "<leader>hr",
      selection = "<leader>hs",
      function_ref = "<leader>hf",
    },
  },
}
```

For full control, disable the built-in mappings and map the public actions yourself:

```lua
{
  "TianZuo555/herdr.nvim",
  opts = { keymaps = false },
  config = function(_, opts)
    local herdr = require("herdr")
    herdr.setup(opts)

    vim.keymap.set({ "n", "x" }, "<leader>hr", herdr.share_file, { desc = "Share file with Herdr" })
    vim.keymap.set("x", "<leader>hs", herdr.share_selection, { desc = "Share selection with Herdr" })
    vim.keymap.set({ "n", "x" }, "<leader>hf", herdr.share_function, { desc = "Share function with Herdr" })
  end,
}
```

`share_selection` should be mapped in Visual mode. `share_file` and `share_function` support both Normal and Visual modes.

## API

You can send arbitrary text through the same Herdr-aware transport:

```lua
require("herdr").send_or_copy("Please inspect README.md:10-20", {
  label = "prompt reference",
})
```

The plugin uses `herdr pane send-text`, so it inserts text without pressing Enter. After a successful send, `herdr agent focus` moves focus to that agent pane. Set `focus_after_send = false` to remain in Neovim.

## How pane selection works

1. Neovim must be running inside Herdr (`HERDR_ENV=1`).
2. The plugin lists panes in `HERDR_WORKSPACE_ID`.
3. It keeps detected agent panes whose `workspace_id` matches `HERDR_WORKSPACE_ID` and excludes Neovim's own pane.
4. One match is selected automatically; multiple matches across any workspace tab open `vim.ui.select`.
5. No match falls back to the configured clipboard register.

Run `:checkhealth herdr` to diagnose the executable, environment IDs, and same-workspace agent discovery.

## License

MIT
