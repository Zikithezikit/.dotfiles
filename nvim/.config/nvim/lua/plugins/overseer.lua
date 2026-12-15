-- Task runner, from LazyVim's editor.overseer extra: <leader>oo runs a task (Makefile targets are
-- listed), <leader>ow toggles the task list, <leader>ot picks an action (restart, watch, ...).
--
-- The make template below replaces overseer's, which only finds a file named "Makefile": make also
-- reads "makefile" (Exercism's name) and "GNUmakefile". Targets are listed the same way, with
-- `make -rRpq` (which still runs the makefile's $(shell ...) calls), and a make task's compiler errors
-- go to the quickfix list like :make's did, opened if the build fails.
local function makefile(dir)
  return vim.fs.find({ "GNUmakefile", "makefile", "Makefile" }, { upward = true, type = "file", path = dir })[1]
end

local function make_targets(search, cb)
  local file = makefile(search.dir)
  if not file then
    return "No makefile found"
  elseif vim.fn.executable("make") == 0 then
    return 'Command "make" not found'
  end
  local cwd = vim.fs.dirname(file)
  local opts = { cwd = cwd, text = true, env = { LANG = "C.UTF-8" } }
  vim.system(
    { "make", "-rRpq" },
    opts,
    vim.schedule_wrap(function(out)
      if out.code > 1 then -- -q exits 1 when a target is out of date
        return cb(out.stderr ~= "" and out.stderr or "Error running make")
      end
      local tasks, in_files, prev = {}, false, ""
      for line in vim.gsplit(out.stdout, "\n") do
        if vim.startswith(line, "# Files") then
          in_files = true
        elseif vim.startswith(line, "# Finished Make") then
          break
        elseif in_files and line:match("^[^.#%s][^:]*:") and not vim.startswith(prev, "# Not a target") then
          local target = line:match("^([^:]+):")
          table.insert(tasks, {
            name = "make " .. target,
            builder = function()
              return {
                cmd = { "make", target },
                cwd = cwd,
                components = { { "on_output_quickfix", open_on_exit = "failure" }, "default" },
              }
            end,
          })
        end
        prev = line
      end
      cb(tasks)
    end)
  )
end

return {
  "stevearc/overseer.nvim",
  opts = { disable_template_modules = { "overseer.template.make" } },
  config = function(_, opts)
    local overseer = require("overseer")
    overseer.setup(opts)
    overseer.register_template({
      name = "make",
      cache_key = function(search)
        return makefile(search.dir)
      end,
      generator = make_targets,
    })
  end,
}
