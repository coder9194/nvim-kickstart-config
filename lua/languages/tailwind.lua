return {
  {
    'razak17/tailwind-fold.nvim',
    ft = require('plugins.tailwind-fold.constants').ALLOWED_FILE_TYPES,
    opts = function()
      -- Clears any autocmds registered by setup() and ensures the group exists before remove_plugin_buf_enter_listeners() runs.
      vim.api.nvim_create_augroup('conceal_class_name', { clear = true })

      local tailwind_group = vim.api.nvim_create_augroup('TailwindFoldPerf', { clear = true })

      vim.api.nvim_create_autocmd('InsertEnter', {
        group = tailwind_group,
        desc = 'Disable tailwind fold when entering insert mode',
        callback = function(ev)
          if require('plugins.tailwind-fold.utils').is_tailwind_buffer(ev.buf) then
            require('plugins.tailwind-fold.utils').disable_tailwind_fold()
          end
        end,
      })

      vim.api.nvim_create_autocmd('InsertLeave', {
        group = tailwind_group,
        desc = 'Enable tailwind fold when leaving insert mode',
        callback = function(ev)
          if require('plugins.tailwind-fold.utils').is_tailwind_buffer(ev.buf) then
            require('plugins.tailwind-fold.utils').enable_tailwind_fold()
          end
        end,
      })

      vim.api.nvim_create_autocmd('BufEnter', {
        group = tailwind_group,
        desc = 'Toggle tailwind className fold when entering to / exiting from a diffview',
        callback = function(ev)
          if not require('plugins.tailwind-fold.utils').is_tailwind_buffer(ev.buf) then
            return
          end

          if require('utils.diffview').is_diffview_tab() then
            require('plugins.tailwind-fold.utils').disable_tailwind_fold()
          else
            require('plugins.tailwind-fold.utils').enable_tailwind_fold()
          end
        end,
      })
    end,
  },
  {
    'ruicsh/tailwindcss-dial.nvim',
    dependencies = { 'monaqa/dial.nvim' },
    opts = {
      -- group = "default", -- optional, defaults to "default"
      -- ft = { "typescriptreact", "astro" }, -- optional
    },
    -- stylua: ignore
    keys = {
      { mode = 'n', '<C-a>', function() require('dial.map').manipulate('increment', 'normal') end, { desc = 'Increment Target' }, },
      { mode = 'n', '<C-x>', function() require('dial.map').manipulate('decrement', 'normal') end, { desc = 'Decrement Target' }, },
      { mode = 'v', '<C-a>', function() require('dial.map').manipulate('increment', 'visual') end, { desc = 'Increment Target' }, },
      { mode = 'v', '<C-x>', function() require('dial.map').manipulate('decrement', 'visual') end, { desc = 'Decrement Target' }, },
    },
  },
  {
    'ruicsh/tailwind-hover.nvim',
    keys = {
      { '<leader><s-k>', '<cmd>TailwindHover<cr>', desc = 'Tailwind: Hover' },
    },
    dependencies = {
      'nvim-treesitter/nvim-treesitter',
    },
    opts = {},
  },
  {
    'ruicsh/tailwindcss-shades.nvim',
    opts = {},
  },
}
