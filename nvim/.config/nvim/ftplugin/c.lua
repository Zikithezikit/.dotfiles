-- C buffer-local settings. Neovim's cpp ftplugin sources this file too: C++ keeps LazyVim's defaults.
if vim.bo.filetype ~= "c" then
  return
end

local buf, file = vim.api.nvim_get_current_buf(), vim.api.nvim_buf_get_name(0)

-- Format on save only a file that was already formatted when opened: clang-format, with the project's
-- .clang-format or clangd's LLVM fallback, finds nothing to change in it. Otherwise LazyVim reformats the
-- whole file on every save: a one-line edit to the kernel's list.h would rewrite 126 of its 1270 lines.
-- New files still format; <leader>uF turns it on for the buffer anyway.
if vim.b.autoformat == nil and vim.uv.fs_stat(file) and vim.fn.executable("clang-format") == 1 then
  vim.b.autoformat = false -- until the check says the file is clean
  vim.system({ "clang-format", "--dry-run", "--Werror", "--fallback-style=llvm", file }, {}, function(res)
    if res.code == 0 then
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(buf) then
          vim.b[buf].autoformat = nil
        end
      end)
    end
  end)
end

-- Indent like the file does (tabs, 4 spaces, ...) instead of LazyVim's 2 spaces, since format on save
-- won't fix it in an unformatted file. A project's .editorconfig takes precedence.
require("guess-indent").set_from_buffer(buf, true, true)
