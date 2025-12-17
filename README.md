# gostructs.nvim

Neovim plugin for [gostructs](https://github.com/gostructs/gostructs) - detect unused and duplicate structs in Go code.

## Requirements

- Neovim >= 0.10
- [gostructs](https://github.com/gostructs/gostructs) installed

```bash
go install github.com/gostructs/gostructs@latest
```

## Installation

### lazy.nvim

```lua
{
  "gostructs/gostructs.nvim",
  ft = "go",
  opts = {},
}
```

### vim-plug

```vim
Plug 'gostructs/gostructs.nvim'
```

Then in your config:

```lua
require("gostructs").setup()
```

## Configuration

```lua
require("gostructs").setup({
  -- Path to gostructs binary (default: "gostructs")
  bin = "gostructs",

  -- Additional arguments passed to gostructs
  args = {},

  -- Run analysis on save (default: true)
  run_on_save = true,

  -- Diagnostic severity (default: WARN)
  diagnostic_severity = vim.diagnostic.severity.WARN,
})
```

## Commands

| Command | Description |
|---------|-------------|
| `:GoStructs` | Run gostructs analysis |
| `:GoStructsClear` | Clear diagnostics |

## Usage with nvim-lint

If you prefer using [nvim-lint](https://github.com/mfussenegger/nvim-lint):

```lua
require("lint").linters.gostructs = require("gostructs.linter")
require("lint").linters_by_ft.go = { "gostructs" }
```

## License

BSD 3-Clause
