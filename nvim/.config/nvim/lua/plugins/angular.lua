-- Angular, on top of LazyVim's lang.angular extra. Like VS Code, each file gets one server: vtsls
-- for .ts files, where the Angular tsserver plugin makes a rename update the templates too, and
-- angularls for templates. With both on .ts files every reference was listed twice, and the
-- extra's fix for a doubled rename prompt left templates with no rename at all.
-- shortcut: gr in a .ts file lists template uses as Angular's *.ngtypecheck.ts shims, not the
-- template lines; gr in the template finds the exact spots.

-- Angular 20+ names a template after its component (app.html next to app.ts), which the extra's
-- *.component.html rule misses; Neovim itself only spots @if/*ngIf/... in the first 40 lines.
vim.filetype.add({
  pattern = {
    [".*%.html"] = function(path)
      if vim.uv.fs_stat(path:sub(1, -5) .. "ts") then
        return "htmlangular"
      end
    end,
  },
})

return {
  "neovim/nvim-lspconfig",
  opts = function(_, opts)
    if not opts.servers.angularls then
      return -- the extra is off
    end
    opts.servers.angularls.filetypes = { "html", "htmlangular" }
    opts.setup.angularls = nil -- the extra's rename switch-off
    for _, plugin in ipairs(opts.servers.vtsls.settings.vtsls.tsserver.globalPlugins) do
      -- the extra names the server package, which is no tsserver plugin; the plugin ships inside it
      if plugin.name == "@angular/language-server" then
        plugin.name = "@angular/language-service"
        -- vtsls runs the project's own TypeScript once node_modules has one
        plugin.enableForWorkspaceTypeScriptVersions = true
      end
    end
  end,
}
