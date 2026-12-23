require("config.lazy")
require('danson')

local trainmark_setup = vim.fn.expand("~/.codex/worktrees/trainmark-site-playground/workout-app/packages/trainmark-lsp/neovim.lua")
if vim.fn.filereadable(trainmark_setup) == 1 then
  dofile(trainmark_setup)
end
