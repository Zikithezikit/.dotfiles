-- CSS, SCSS and Less. cssls: completion, hover docs and validation; css_variables: completion,
-- hover and go-to-definition for custom properties (--name) defined in other files, like the
-- global styles.css (cssls only sees the current file). Formatting stays with prettier.
return {
  {
    "neovim/nvim-lspconfig",
    opts = { servers = { cssls = {}, css_variables = {} } },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "css", "scss" } },
  },
}
