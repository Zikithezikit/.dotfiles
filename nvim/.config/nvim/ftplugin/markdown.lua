-- Markdown buffer-local settings.
--
-- Sourced by Neovim's own filetype detection, so it applies to the first buffer of a session.
-- A FileType autocmd in lua/config/autocmds.lua would not: that file is sourced on the VeryLazy
-- event, which fires after the first file has been read and its FileType event has already gone
-- out, so under `nvim <file>` the autocmd would never run for the only buffer that exists.

-- Give folded notes a readable summary line instead of the raw first line.
--
-- LazyVim sets `foldtext = ""` globally and opts LSP-attached buffers into `foldmethod = "expr"`
-- with an LSP or treesitter `foldexpr` (LazyVim lsp/init.lua:196, treesitter.lua:131), so folding
-- already works in markdown without anything here. What was missing is the display half: with
-- foldtext empty, a closed fold renders as the bare first line, so a folded `## Key ideas` section
-- and a folded frontmatter block look alike and nothing signals that content is hidden.
-- vim.lsp.foldtext() appends the line count and a mid-ellipsis.
--
-- foldmethod and foldexpr are deliberately not set. LazyVim's set_default() claims them on a
-- first-wins basis, and which of the two providers wins depends on attach order; overriding
-- either here would silently disable folding ranges from the other.
vim.opt_local.foldtext = "v:lua.vim.lsp.foldtext()"
