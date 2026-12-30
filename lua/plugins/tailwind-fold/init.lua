return {
  'razak17/tailwind-fold.nvim',
  dependencies = { 'nvim-treesitter/nvim-treesitter' },
  ft = require('plugins.tailwind-fold.constants').ALLOWED_FILE_TYPES,
  config = function()
    require('tailwind-fold').setup()
  end,
}
