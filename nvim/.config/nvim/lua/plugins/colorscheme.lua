-- Catppuccin Mocha everywhere: ghostty (theme = Catppuccin Mocha), tmux (dracula/tmux with @dracula-colors) and here.
-- LazyVim already ships the catppuccin spec; auto_integrations themes every installed plugin.
return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = {
      flavour = "mocha",
      -- darker backgrounds for more contrast; base matches ghostty's background
      color_overrides = { mocha = { base = "#11111b", mantle = "#0b0b12", crust = "#07070c" } },
      styles = {
        comments = { "italic" },
        conditionals = { "italic" },
        keywords = { "italic" },
      },
    },
  },

  {
    "LazyVim/LazyVim",
    opts = {
      -- not "catppuccin": nvim 0.12 ships its own colors/catppuccin.vim, which :colorscheme picks over the plugin's .lua
      colorscheme = "catppuccin-mocha",
    },
  },
}
