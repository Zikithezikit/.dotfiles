-- Home screen: block-letter header in a catppuccin gradient, today's date, keys, recent files, projects, git status.
-- Icons are \u{} escapes so they survive editors and tools that drop Nerd Font glyphs.

-- every line must be the same width: snacks centers each one on its own
local header = [[
██╗  ██╗ █████╗ ██╗███╗   ███╗ ██████╗ ██╗   ██╗██╗███████╗
██║  ██║██╔══██╗██║████╗ ████║██╔═══██╗██║   ██║██║██╔════╝
███████║███████║██║██╔████╔██║██║   ██║██║   ██║╚═╝███████╗
██╔══██║██╔══██║██║██║╚██╔╝██║██║   ██║╚██╗ ██╔╝   ╚════██║
██║  ██║██║  ██║██║██║ ╚═╝ ██║╚██████╔╝ ╚████╔╝    ███████║
╚═╝  ╚═╝╚═╝  ╚═╝╚═╝╚═╝     ╚═╝ ╚═════╝   ╚═══╝     ╚══════╝
]]

-- catppuccin mocha, mauve -> teal, one color per header line
local gradient = { "#cba6f7", "#b4befe", "#89b4fa", "#74c7ec", "#89dceb", "#94e2d5" }

local function header_section()
  local sections = {}
  for i, line in ipairs(vim.split(header, "\n", { trimempty = true })) do
    vim.api.nvim_set_hl(0, "DashboardHeader" .. i, { fg = gradient[i] })
    sections[#sections + 1] = { text = { { line, hl = "DashboardHeader" .. i } }, align = "center" }
  end
  local hour = tonumber(os.date("%H"))
  local greeting = hour < 5 and "Good night" or hour < 12 and "Good morning" or hour < 18 and "Good afternoon" or "Good evening"
  sections[#sections + 1] = {
    text = { { greeting, hl = "SnacksDashboardKey" }, { "  ·  " .. os.date("%A, %d %B"), hl = "SnacksDashboardDesc" } },
    align = "center",
    padding = 2,
  }
  return sections
end

return {
  {
    "folke/snacks.nvim",
    opts = {
      styles = { dashboard = { wo = { cursorline = true } } }, -- highlight the selected entry, not just a block cursor
      dashboard = {
        width = 70, -- room for recent-file paths without squashing them to ~/.d/n/.c/...
        preset = {
          -- stylua: ignore
          keys = {
            { icon = "\u{f002} ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
            { icon = "\u{f022} ", key = "g", desc = "Find Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
            { icon = "\u{f423} ", key = "c", desc = "Config", action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})" },
            { icon = "\u{e348} ", key = "s", desc = "Restore Session", section = "session" },
            { icon = "\u{f04b2} ", key = "l", desc = "Lazy", action = ":Lazy" },
            { icon = "\u{f426} ", key = "q", desc = "Quit", action = ":qa" },
          },
        },
        sections = {
          header_section,
          { section = "keys", padding = 1 },
          { icon = "\u{f0c5} ", title = "Recent Files", section = "recent_files", cwd = true, limit = 5, indent = 2, padding = 1 },
          -- the lower sections drop out on short windows (rows counted from the top) so nothing scrolls off screen;
          -- snacks re-checks `enabled` on resize
          -- stylua: ignore
          { icon = "\u{f07b} ", title = "Projects", section = "projects", limit = 4, indent = 2, padding = 1,
            enabled = function() return vim.o.lines >= 33 end },
          {
            icon = "\u{f1d3} ",
            title = "Git Status",
            section = "terminal",
            enabled = function()
              return vim.o.lines >= 40 and Snacks.git.get_root() ~= nil
            end,
            cmd = "git status --short --branch --renames",
            height = 5,
            padding = 1,
            ttl = 5 * 60,
            indent = 3,
          },
          { section = "startup", icon = "" },
        },
      },
    },
  },
}
