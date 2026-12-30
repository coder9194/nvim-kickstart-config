local function remove_plugin_buf_enter_listeners()
  vim.api.nvim_clear_autocmds { group = 'conceal_class_name', event = 'BufEnter' }
end

local M = {}
function M.is_tailwind_buffer(buf)
  local tailwind_filetypes = vim.iter(require('plugins.tailwind-fold.constants').ALLOWED_FILE_TYPES):fold({}, function(acc, ft)
    acc[ft] = true
    return acc
  end)

  return vim.api.nvim_buf_is_valid(buf) and tailwind_filetypes[vim.bo[buf].filetype] == true
end

function M.enable_tailwind_fold()
  vim.cmd 'TailwindFoldEnable'
  remove_plugin_buf_enter_listeners()
  require('utils.log').debug 'TailwindFoldEnable'
end

function M.disable_tailwind_fold()
  vim.cmd 'TailwindFoldDisable'
  remove_plugin_buf_enter_listeners()
  require('utils.log').debug 'TailwindFoldDisable'
end

return M
