-- LazyVim runs mason-lspconfig with automatic_enable, so EVERY server ever installed in Mason starts on
-- every buffer unless it is listed below with enabled = false. That was the source of the crashing
-- ltex-ls (Java), ast-grep complaining about missing sgconfig, and jedi duplicating basedpyright.
local off = { enabled = false }
local watching = {} -- project roots whose compile_commands.json we are waiting for

-- clangd root groups are tried in order: a compile database wins, then the repo root, then any build file
-- (LazyVim's flat list had no CMakeLists.txt, leaving CMake projects outside git rootless). make also
-- reads "makefile" (Exercism's name) and "GNUmakefile".
local clangd_markers = {
  { "compile_commands.json", "compile_flags.txt" },
  { ".git" },
  { "CMakeLists.txt", "Makefile", "makefile", "GNUmakefile", "meson.build", "build.ninja", "configure.ac" },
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

-- C or C++? Neovim calls every .h cpp (Vim moved to C in 2025, not yet ported: neovim#41990), and clangd
-- parses a .h with no compile command as Objective-C++. A project is C when its C sources outnumber its
-- C++ ones: big C projects carry a few C++ files (the kernel: 37805 .c, 8 C++ tools and tests).
-- Git-tracked files only: build/ holds CMake's CMakeCXXCompilerId.cpp even in pure C projects.
local cxx_ext = { cpp = true, cc = true, cxx = true, ["c++"] = true, hpp = true, hh = true, hxx = true }
local c_roots = {}
local function is_c_project(root)
  if not root then
    return true -- no project to ask: C, as in Vim
  end
  if c_roots[root] == nil then
    local c, cxx = 0, 0
    local function count(name)
      local ext = name:match("%.([^./]+)$")
      c, cxx = c + (ext == "c" and 1 or 0), cxx + (cxx_ext[ext] and 1 or 0)
    end
    local pathspec = { "*.c" }
    for ext in pairs(cxx_ext) do
      table.insert(pathspec, "*." .. ext)
    end
    local git = vim.system({ "git", "ls-files", "-z", "--", unpack(pathspec) }, { cwd = root, text = true }):wait()
    if git.code == 0 then
      for name in git.stdout:gmatch("[^%z]+") do
        count(name)
      end
    else -- not a repo: look a few levels down, skipping hidden and build dirs
      local function skip(dir)
        local base = vim.fs.basename(dir)
        return not base:find("^[.]") and not base:find("^build")
      end
      for name in vim.fs.dir(root, { depth = 3, skip = skip }) do
        count(name)
      end
    end
    c_roots[root] = c >= cxx
  end
  return c_roots[root]
end
-- .h: C++ or Objective-C syntax in its first 100 lines decides (Vim's rule), otherwise the project does:
-- clangd's root. A file in no project (a system header reached by go-to-definition) follows the project
-- nvim was opened in. Only project roots get scanned: a home directory with a cloud mount takes seconds.
vim.filetype.add({
  extension = {
    h = function(path, bufnr)
      -- bufnr is -1 when only a filename is matched (pickers, icons): no contents to read
      local lines = bufnr and bufnr >= 0 and vim.api.nvim_buf_get_lines(bufnr, 0, 100, false) or {}
      for _, line in ipairs(lines) do
        local word = line:match("^%s*(@?[%w_]+)%f[^%w_]")
        if word == "@class" or word == "@interface" or word == "@end" then
          return "objcpp"
        elseif word == "class" or word == "namespace" or word == "template" or word == "using" then
          return "cpp"
        end
      end
      local root = vim.fs.root(path, clangd_markers) or vim.fs.root(vim.fn.getcwd(), clangd_markers)
      return is_c_project(root) and "c" or "cpp"
    end,
  },
})

-- Short lines: the notification window cuts off the rest of a long one. Until VeryLazy loads noice,
-- vim.notify can be the built-in one (LazyVim only queues the first 500ms of startup), and a slow
-- startup then stops at a hit-enter prompt on a two-line message: hold it until VeryLazy.
local function warn(msg)
  if vim.g.did_very_lazy then
    return vim.notify(msg, vim.log.levels.WARN)
  end
  vim.api.nvim_create_autocmd("User", {
    pattern = "VeryLazy",
    once = true,
    -- noice, loaded on VeryLazy, takes over vim.notify one event-loop tick later
    callback = vim.schedule_wrap(function()
      vim.notify(msg, vim.log.levels.WARN)
    end),
  })
end

-- clangd attach checks. An LspAttach autocmd, not the server's on_attach: that would replace
-- nvim-lspconfig's, which defines :LspClangdSwitchSourceHeader (LazyVim's <leader>ch).
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client or client.name ~= "clangd" then
      return
    end
    -- ESP-IDF project without ESP mode: the errors are certain, so say why (once)
    if not idf and vim.fs.root(ev.buf, "sdkconfig") then
      if not esp_hint_shown then
        esp_hint_shown = true
        warn("clangd: this is an ESP-IDF project.\nFor ESP support quit, run `idf`, and start nvim again.")
      end
      return
    end
    local root = client.root_dir
    if not root or watching[root] then
      return
    end
    local function has_db()
      -- clangd also looks in build/ by itself (where ESP-IDF writes it)
      return vim.fn.filereadable(root .. "/compile_commands.json") == 1
        or vim.fn.filereadable(root .. "/compile_flags.txt") == 1
        or vim.fn.filereadable(root .. "/build/compile_commands.json") == 1
    end
    if has_db() then
      return
    end
    warn(
      ("clangd: no compile_commands.json in %s\nInclude errors are expected. %s"):format(
        vim.fn.fnamemodify(root, ":~"),
        vim.uv.fs_stat(root .. "/sdkconfig") and "Run idf.py build, then :LspRestart."
          or "Press <leader>cB to generate it."
      )
    )
    -- clangd only reads the compile database at startup (LSP file watching is off), so restart it once it appears
    local w = vim.uv.new_fs_event()
    watching[root] = w
    w:start(
      root,
      {},
      vim.schedule_wrap(function()
        -- one directory write fires several events: act on the first only
        if watching[root] == w and has_db() then
          w:close()
          watching[root] = nil
          vim.cmd("lsp restart clangd")
        end
      end)
    )
  end,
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
            local root, init = config.root_dir, {}
            -- ESP mode: use the project's build/ database for every file, so the IDF sources above get real flags
            if idf and root and vim.uv.fs_stat(root .. "/sdkconfig") then
              init.compilationDatabasePath = root .. "/build"
            end
            -- C project: a file with no compile command takes its language from its extension, so a .h
            -- is C, not Objective-C++ (-xnone cancels clangd's -x for headers; .cpp files stay C++).
            -- A compile database already gets headers right: they inherit -x c-header from their .c file.
            -- No root: the same project as the .h filetype rule above.
            if is_c_project(root or vim.fs.root(vim.fn.getcwd(), clangd_markers)) then
              init.fallbackFlags = { "-xnone" }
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
          -- <leader>cB generates compile_commands.json with the project's own build system.
          -- This list replaces LazyVim's clangd keys, so it repeats their <leader>ch.
          keys = {
            { "<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", desc = "Switch Source/Header (C/C++)" },
            {
              "<leader>cB",
              function()
                -- the topmost build file in the repo: big projects have a Makefile (CMakeLists.txt,
                -- meson.build) in every directory, and only the top one builds the whole project
                local git = vim.fs.root(0, ".git")
                local found = vim.fs.find({ "CMakeLists.txt", "meson.build", "Makefile", "makefile", "GNUmakefile" }, {
                  upward = true,
                  path = vim.fs.dirname(vim.api.nvim_buf_get_name(0)),
                  stop = git and vim.fs.dirname(git) or vim.env.HOME,
                  limit = math.huge,
                })
                local root = found[1] and vim.fs.dirname(found[#found]) or git or vim.fn.getcwd()
                local function has(file)
                  return vim.uv.fs_stat(root .. "/" .. file)
                end
                -- the Linux kernel has its own generator, run after a build (needs a .config: make defconfig)
                local kernel = has("scripts/clang-tools/gen_compile_commands.py")
                local cmd = has("CMakeLists.txt")
                    and "cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && ln -sf build/compile_commands.json ."
                  or has("meson.build") and "meson setup build && ln -sf build/compile_commands.json ."
                  or kernel and ("make -j%d compile_commands.json"):format(vim.uv.available_parallelism())
                  or "bear -- make -B"
                Snacks.terminal(cmd, { cwd = root })
              end,
              desc = "Generate compile_commands.json",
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
