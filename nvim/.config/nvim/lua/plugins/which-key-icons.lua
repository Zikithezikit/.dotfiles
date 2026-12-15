-- Icons for the LazyVim leader menu.
--
-- which-key v3 has icons on by default: 41 built-in rules already cover LazyVim's bundled
-- plugins, and `opts.icons.rules` is PREPENDED to those rather than replacing them, so this
-- file only needs to cover what they miss. `pattern` matches the keymap's *description*
-- (lowercased, raw Lua pattern) -- not the plugin name -- which is why the rules below are
-- word-anchored with %f[%a] to avoid matching inside unrelated words.
--
-- Icons must go through which-key's `spec`, not through a lazy.nvim `keys` entry.
-- `vim.keymap.set` rejects unknown opts, so `icon = "..."` on a keymap is a runtime error:
--     E5108: vim/keymap.lua:0: invalid key: icon
-- lazy.nvim forwards everything except mode/id/ft/rhs/lhs straight to vim.keymap.set, so it
-- blows up the moment the mapping is materialised. Spec entries with no `rhs` are nodes, not
-- mappings, so they attach an icon to an existing keymap instead of adding one.
--
-- Requires a Neovim restart (not :Lazy reload) -- which-key defers its real work to VimEnter.
--
-- Every glyph below was looked up by name in the installed VictorMono Nerd Font with
-- fontTools; the name is in the comment so the codepoint is traceable.

return {
  {
    "folke/which-key.nvim",
    opts = {
      icons = {
        rules = {
          -- `pattern` is only valid HERE, in icons.rules (an IconRule). Putting one in `spec`
          -- fails validation: "Invalid field `pattern`" from mappings.lua:167, because a spec
          -- entry is a Mapping and that has no such field.
          --
          -- pattern matches the *description* (lowercased, raw Lua pattern) -- not the plugin
          -- name -- so keep it word-anchored or "git" also hits "legitimate". These run before
          -- which-key's 41 built-ins, which stay reachable as a fallback.

          -- provider form: resolved through mini.icons, keeping its own highlight.
          -- mini.icons is what LazyVim 16 ships, and which-key tries it first in its provider
          -- list, so no extra dependency is needed.
          --
          -- Both names verified to resolve (U+F02A2 / U+F0320). Note that a name mini.icons
          -- does not know returns nil and the rule is skipped silently -- an "lsp" filetype
          -- rule was tried and removed for exactly that reason.
          { pattern = "%f[%a]git", cat = "filetype", name = "git", color = "orange" },
          { pattern = "%f[%a]python", cat = "filetype", name = "python", color = "yellow" },
        },
      },
    },
  },
}