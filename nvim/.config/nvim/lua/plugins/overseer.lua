-- Task runner, from LazyVim's editor.overseer extra: <leader>oo runs a task (Makefile targets are
-- listed), <leader>ow toggles the task list, <leader>ot picks an action (restart, stop, ...).
-- A make task's compiler errors go to the quickfix list like :make's did, opened if the build fails.
return {
  "stevearc/overseer.nvim",
  config = function(_, opts)
    local overseer = require("overseer")
    overseer.setup(opts)
    overseer.add_template_hook({ module = "^make$" }, function(task, util)
      util.add_component(task, { "on_output_quickfix", open_on_exit = "failure" })
    end)
  end,
}
