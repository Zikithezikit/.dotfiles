-- Detects a file's indentation (tabs, 2/4/8 spaces) from its contents. Only C buffers ask, from
-- ftplugin/c.lua: there format on save is off in files that aren't already formatted.
return {
  {
    "NMAC427/guess-indent.nvim",
    lazy = true,
    opts = {
      auto_cmd = false,
      -- a tab is 8 columns in C (the kernel, git, GNU, BSD); LazyVim's tabstop=2 squashes their code
      on_tab_options = { expandtab = false, tabstop = 8, shiftwidth = 8 },
      on_space_options = { expandtab = true, tabstop = 8, softtabstop = "detected", shiftwidth = "detected" },
    },
  },
}
