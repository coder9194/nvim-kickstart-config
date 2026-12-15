return {
  -- A task runner and job management plugin for Neovim
  -- https://github.com/stevearc/overseer.nvim
  -- NOTE:
  -- Overseer will now load all templates under `/lua/overseer/template`
  {
    'stevearc/overseer.nvim',
    config = function()
      -- Register custom component
      require 'overseer.component.my_component.init'

      -- Wrap Task.new so every task (templates, OverseerShell, and direct new_task calls) runs in headless nvim
      local Task = require 'overseer.task'
      if not Task._headless_wrapped then
        local original_task_new = Task.new
        Task._headless_wrapped = true
        ---@diagnostic disable-next-line: duplicate-set-field
        Task.new = function(opts)
          if type(opts) == 'table' and opts.metadata and opts.metadata._noop then
            return nil
          end
          return original_task_new(require('utils.nvim').wrap_cmd_in_headless_nvim(opts))
        end
      end

      require('utils.overseer').load_current_workspace_templates()

      require('overseer').setup {
        task_list = {
          bindings = {
            ['<c-h>'] = '<c-w>h',
            ['<c-l>'] = '<c-w>l',
            ['<c-j>'] = '<c-w>j',
            ['<c-k>'] = '<c-w>k',
          },
        },
      }
    end,
    keys = {
      { '<leader>ar', '<cmd>OverseerShell<cr>', desc = 'Run raw command' },
      { '<leader>as', '<cmd>OverseerRun<cr>', desc = 'Select and start task' },
      { '<leader>at', '<cmd>OverseerToggle<cr>', desc = 'Show running tasks' },
      { '<leader>aq', '<cmd>:OverseerTaskAction<cr>', desc = 'Show quick actions of last task' },
    },
  },
}
