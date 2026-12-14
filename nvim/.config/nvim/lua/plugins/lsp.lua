-- LazyVim runs mason-lspconfig with automatic_enable, so EVERY server ever installed in Mason starts on
-- every buffer unless it is listed below with enabled = false. That was the source of the crashing
-- ltex-ls (Java), ast-grep complaining about missing sgconfig, and jedi duplicating basedpyright.
local off = { enabled = false }
local watching = {} -- project roots whose compile_commands.json we are waiting for

-- clangd root groups are tried in order: a compile database wins, then the repo root, then any build file
-- (LazyVim's flat list had no CMakeLists.txt, leaving CMake projects outside git rootless)
local clangd_markers = {
  { "compile_commands.json", "compile_flags.txt" },
  { ".git" },
  { "CMakeLists.txt", "Makefile", "meson.build", "build.ninja", "configure.ac" },
}
-- let clangd ask the real compiler for its system include paths (fixes bogus 'stdio.h not found')
local query_driver = "--query-driver=/usr/bin/**/*,/usr/local/bin/**/*,/usr/lib/**/*"

-- ESP-IDF mode is opt-in: on only when nvim starts from a shell where `idf` ran (it sets IDF_PATH).
-- Without it, clangd is plain C/C++: no ESP toolchains, no sdkconfig root, no build/ database redirect.
local idf, idf_tools = vim.env.IDF_PATH, vim.env.IDF_TOOLS_PATH
local esp_hint_shown = false
if idf then
  table.insert(clangd_markers[1], "sdkconfig") -- ESP-IDF project root; its compile database is in build/
  -- the cross compilers also give clangd the xtensa/riscv target
  query_driver = query_driver .. "," .. idf_tools .. "/**/*-elf-gcc," .. idf_tools .. "/**/*-elf-g++"
end

-- C-only projects. Neovim calls every .h cpp (Vim moved to C in 2025, not yet ported: neovim#41990),
-- and clangd parses a .h with no compile command as Objective-C++. Both ask this, cached per root.
local cxx_ext = { cpp = true, cc = true, cxx = true, ["c++"] = true, hpp = true, hh = true, hxx = true }
local cxx_roots = {}
local function has_cxx(root)
  if cxx_roots[root] == nil then
    -- git-tracked files only: build/ holds CMake's CMakeCXXCompilerId.cpp even in pure C projects
    local pathspec = vim.tbl_map(function(e)
      return "*." .. e
    end, vim.tbl_keys(cxx_ext))
    local git = vim.system({ "git", "ls-files", "--", unpack(pathspec) }, { cwd = root, text = true }):wait()
    local found = git.code == 0 and git.stdout ~= ""
    if git.code ~= 0 then -- not a repo: look a few levels down, skipping hidden and build dirs
      local function skip(dir)
        local base = vim.fs.basename(dir)
        return not base:find("^[.]") and not base:find("^build")
      end
      for name in vim.fs.dir(root, { depth = 3, skip = skip }) do
        if cxx_ext[name:match("%.([^./]+)$")] then
          found = true
          break
        end
      end
    end
    cxx_roots[root] = found
  end
  return cxx_roots[root]
end
-- files outside any repo (system headers from go-to-definition) follow the project nvim was opened in
vim.filetype.add({
  extension = {
    h = function(path)
      return has_cxx(vim.fs.root(path, ".git") or vim.fn.getcwd()) and "cpp" or "c"
    end,
  },
})

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        jedi_language_server = off, -- basedpyright covers it
        ltex = off,
        ltex_plus = off,
        ast_grep = off, -- needs an sgconfig.yml per project, errors everywhere else
        esbonio = off, -- Sphinx/rst only
        autotools_ls = off,
        djls = off, -- duplicates djlsp (django.lua)

        basedpyright = {
          -- manage.py: Django projects often have no pyproject.toml, which left the server rootless
          root_markers = { "pyproject.toml", "manage.py", "setup.py", "setup.cfg", "requirements.txt", "pyrightconfig.json", ".git" },
          -- pyright never discovers a project .venv on its own: point it at one (or the active $VIRTUAL_ENV)
          before_init = function(_, config)
            local venv = vim.env.VIRTUAL_ENV or (config.root_dir and config.root_dir .. "/.venv")
            local py = venv and venv .. "/bin/python"
            if py and vim.uv.fs_stat(py) then
              config.settings = vim.tbl_deep_extend("force", config.settings or {}, { python = { pythonPath = py } })
            end
          end,
          settings = {
            basedpyright = {
              disableOrganizeImports = true, -- ruff does it
              analysis = {
                -- default is "recommended": flags every untyped param/return and duplicates ruff
                typeCheckingMode = "standard",
                diagnosticMode = "openFilesOnly",
                autoImportCompletions = true,
                inlayHints = { callArgumentNames = true },
                diagnosticSeverityOverrides = {
                  reportUnusedImport = "none", -- ruff reports these
                  reportUnusedVariable = "none",
                  reportMissingTypeStubs = "none",
                  -- Django: `Model.objects` etc. are runtime-added; add django-stubs to make this exact
                  reportAttributeAccessIssue = "warning",
                },
              },
            },
          },
        },

        ruff = {
          on_attach = function(client)
            client.server_capabilities.hoverProvider = false -- basedpyright hover is better
            client.server_capabilities.documentSymbolProvider = false
          end,
        },

        clangd = {
          root_markers = clangd_markers,
          -- ESP mode: IDF and toolchain sources reached by go-to-definition join the ESP project's clangd.
          -- On their own they'd root at the IDF git repo, which has no compile database: errors everywhere.
          root_dir = idf and function(bufnr, on_dir)
            local file = vim.api.nvim_buf_get_name(bufnr)
            if vim.startswith(file, idf .. "/") or vim.startswith(file, idf_tools .. "/") then
              local project = vim.iter(vim.lsp.get_clients({ name = "clangd" })):find(function(c)
                return c.root_dir and vim.uv.fs_stat(c.root_dir .. "/sdkconfig")
              end)
              if project then
                return on_dir(project.root_dir)
              end
            end
            on_dir(vim.fs.root(bufnr, clangd_markers))
          end or nil,
          before_init = function(params, config)
            if not config.root_dir then
              return
            end
            local init = {}
            -- ESP mode: use the project's build/ database for every file, so the IDF sources above get real flags
            if idf and vim.uv.fs_stat(config.root_dir .. "/sdkconfig") then
              init.compilationDatabasePath = config.root_dir .. "/build"
            end
            -- C-only project: files with no compile command are C, not Objective-C++ (a compile database
            -- already gets headers right: they inherit -x c-header from the .c file they are matched to)
            if not has_cxx(config.root_dir) then
              init.fallbackFlags = { "-xc" }
            end
            params.initializationOptions = vim.tbl_extend("force", params.initializationOptions or {}, init)
          end,
          cmd = {
            "clangd",
            "--background-index",
            "--clang-tidy",
            "--header-insertion=iwyu",
            "--completion-style=detailed",
            "--function-arg-placeholders",
            "--fallback-style=llvm",
            "--all-scopes-completion",
            "--pch-storage=memory",
            "-j=4",
            query_driver,
          },
          on_attach = function(client, bufnr)
            -- ESP-IDF project without ESP mode: the errors are certain, so say why (once)
            if not idf and vim.fs.root(bufnr, "sdkconfig") then
              if not esp_hint_shown then
                esp_hint_shown = true
                vim.notify("clangd: this is an ESP-IDF project. For ESP support quit, run `idf`, and start nvim again.", vim.log.levels.WARN)
              end
              return
            end
            local root = client.root_dir
            if not root or watching[root] then
              return
            end
            local function has_db()
              -- clangd also looks in build/ by itself (where ESP-IDF writes it)
              return vim.fn.filereadable(root .. "/compile_commands.json") == 1 or vim.fn.filereadable(root .. "/compile_flags.txt") == 1
                or vim.fn.filereadable(root .. "/build/compile_commands.json") == 1
            end
            if has_db() then
              return
            end
            vim.notify("clangd: no compile_commands.json in " .. root .. " (include errors are expected). "
              .. (vim.uv.fs_stat(root .. "/sdkconfig") and "Run idf.py build, then :LspRestart."
                or "Press <leader>cB (Make) or <leader>mg (CMake) to generate it."), vim.log.levels.WARN)
            -- clangd only reads the compile database at startup (LSP file watching is off), so restart it once it appears
            local w = vim.uv.new_fs_event()
            watching[root] = w
            w:start(root, {}, vim.schedule_wrap(function()
              -- one directory write fires several events: act on the first only
              if watching[root] == w and has_db() then
                w:close()
                watching[root] = nil
                vim.cmd("lsp restart clangd")
              end
            end))
          end,
          -- A Makefile-only project has no compile_commands.json: <leader>cB generates one with bear.
          keys = {
            {
              "<leader>cB",
              function()
                local root = vim.fs.root(0, { "Makefile", "CMakeLists.txt", ".git" }) or vim.fn.getcwd()
                local cmd = vim.fn.filereadable(root .. "/CMakeLists.txt") == 1
                    and "cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && ln -sf build/compile_commands.json ."
                  or "bear -- make -B"
                Snacks.terminal(cmd, { cwd = root })
              end,
              desc = "Generate compile_commands.json (bear/cmake)",
            },
          },
        },
      },
    },
  },

  -- Formatters/fixers run on save through conform (LSP formatting stays as the fallback)
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        python = { "ruff_fix", "ruff_format", "ruff_organize_imports" },
      },
    },
  },
}
