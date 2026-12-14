-- Visual layer that replaces LazyVim's look: slanted tabs, floating filenames (incline), bubble statusline,
-- rainbow brackets, inline diagnostics, scrollbar.
local icons = LazyVim.config.icons

return {
  -- slanted tabs instead of LazyVim's thin ones (catppuccin colors come from LazyVim's catppuccin spec)
  { "akinsho/bufferline.nvim", opts = { options = { separator_style = "slant" } } },

  -- filename floating in the top-right corner of every window
  {
    "b0o/incline.nvim",
    event = "VeryLazy",
    opts = {
      window = {
        padding = 1,
        margin = { horizontal = 1, vertical = 0 }, -- keep clear of the satellite scrollbar
      },
      hide = { cursorline = true },
      render = function(props)
        local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ":t")
        if name == "" then
          name = "[No Name]"
        end
        local icon, icon_hl = require("mini.icons").get("file", name)
        local res = {}
        local counts = vim.diagnostic.count(props.buf)
        for severity, key in ipairs({ "Error", "Warn", "Info", "Hint" }) do
          if (counts[severity] or 0) > 0 then
            table.insert(res, { icons.diagnostics[key] .. counts[severity] .. " ", group = "Diagnostic" .. key })
          end
        end
        table.insert(res, { icon .. " ", group = icon_hl })
        table.insert(res, { name, gui = props.focused and "bold" or "none" })
        if vim.bo[props.buf].modified then
          table.insert(res, { " ●", group = "DiagnosticWarn" })
        end
        return res
      end,
    },
  },

  -- "bubbles" statusline (the lualine README example), keeping the macro-recording and debugger indicators
  -- and LazyVim's breadcrumb of the LSP symbols around the cursor (class › method › …)
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      -- the sections below replace LazyVim's, which dropped its trouble breadcrumb; same settings, rebuilt here
      local symbols = require("trouble").statusline({
        mode = "symbols",
        groups = {},
        title = false,
        filter = { range = true },
        format = "{kind_icon}{symbol.name:Normal}",
        hl_group = "lualine_c_normal",
      })
      opts.options.component_separators = ""
      opts.options.section_separators = { left = "\u{e0b4}", right = "\u{e0b6}" } -- round bubble caps
      opts.sections = {
        lualine_a = { { "mode", separator = { left = "\u{e0b6}" }, padding = { left = 0, right = 1 } } },
        lualine_b = {
          "branch",
          {
            "diff",
            symbols = { added = icons.git.added, modified = icons.git.modified, removed = icons.git.removed },
            -- gitsigns counts unsaved edits too; lualine's own diff only re-reads the file on save
            source = function()
              local gs = vim.b.gitsigns_status_dict
              return gs and { added = gs.added, modified = gs.changed, removed = gs.removed }
            end,
          },
        },
        lualine_c = {
          {
            symbols.get,
            cond = function()
              return vim.g.trouble_lualine
                and vim.b.trouble_lualine ~= false
                and symbols.has()
                -- hide rather than let nvim chop it into "<…" when it doesn't fit beside the rest of the bar (~50 cols)
                and vim.api.nvim_eval_statusline(symbols.get(), {}).width <= vim.o.columns - 50
            end,
          },
          "%=",
          {
            "diagnostics",
            symbols = {
              error = icons.diagnostics.Error,
              warn = icons.diagnostics.Warn,
              info = icons.diagnostics.Info,
              hint = icons.diagnostics.Hint,
            },
          },
        },
        lualine_x = {
          -- stylua: ignore
          {
            function() return require("noice").api.status.mode.get() end,
            cond = function() return package.loaded["noice"] and require("noice").api.status.mode.has() end,
            color = function() return { fg = Snacks.util.color("Constant") } end,
          },
          -- stylua: ignore
          {
            function() return "  " .. require("dap").status() end,
            cond = function() return package.loaded["dap"] and require("dap").status() ~= "" end,
            color = function() return { fg = Snacks.util.color("Debug") } end,
          },
        },
        lualine_y = { { "filetype", icon_only = true }, "progress" },
        lualine_z = {
          "location",
          {
            function()
              return "\u{f43a} " .. os.date("%R") -- same clock LazyVim's own lualine_z had
            end,
            separator = { right = "\u{e0b4}" },
            padding = { left = 1, right = 0 },
          },
        },
      }
    end,
  },

  { "HiPhish/rainbow-delimiters.nvim" },

  -- diagnostics as a pill under/next to the cursor line instead of LazyVim's end-of-line virtual text
  {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = "LspAttach",
    priority = 1000,
    opts = { preset = "modern" },
  },
  { "neovim/nvim-lspconfig", opts = { diagnostics = { virtual_text = false } } },

  -- scrollbar with search, diagnostic and git marks
  { "lewis6991/satellite.nvim", event = "VeryLazy", opts = {} },
}
