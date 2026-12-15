local M = {}

-- Check whether workspace template exists
---@param workspace_name string
function M.check_has_workspace_template(workspace_name)
  local config_path = require('utils.nvim').get_config_path()
  local is_folder_readable = vim.fn.isdirectory(config_path .. require('constants.overseer').WORKSPACE_TEMPLATES_PATH .. workspace_name)
  local has_workspace_template = is_folder_readable == 1

  return has_workspace_template
end

-- Get parent workspace name, used with strategy of git worktree of `<parent>-<sub>`
---@param workspace_name string
---@return string
function M.get_workspace_parent_name(workspace_name)
  local splitted_name_parts = split_to_table(workspace_name, '-')
  local workspace_parent = require('utils.lua').reduce(splitted_name_parts, function(accumulator, current_value, current_index)
    if current_index == 1 then
      return current_value
    elseif current_index < #splitted_name_parts then
      return accumulator .. '-' .. current_value -- Concatenate with separator
    else
      return accumulator
    end
  end, '')

  return workspace_parent
end

function M.get_workspace_templates(workspace_name)
  local nvim_config_path = require('utils.nvim').get_config_path()
  local overseer_template_path = nvim_config_path .. require('constants.overseer').WORKSPACE_TEMPLATES_PATH

  local templates = {}

  local template_files = require('utils.nvim').get_files_in_directory(overseer_template_path .. '/' .. workspace_name)

  for _, template_full_name in ipairs(template_files) do
    local template_name = require('utils.lua').split_string(template_full_name, '.')[1]
    table.insert(templates, workspace_name .. '/' .. template_name)
  end

  return templates
end

-- Open floating window with custom keymaps
function M.open_floating_window()
  local overseer = require 'overseer'
  local tasks = overseer.list_tasks { recent_first = true }
  if tasks[1] then
    overseer.run_action(tasks[1], 'open float')
  else
    require('utils.log').info 'There are no tasks running'
  end
end

-- Load pre-defined templates for current workspace
function M.load_current_workspace_templates()
  local current_workspace_name = require('utils.nvim').get_current_workspace_name()
  local has_current_workspace_template = require('utils.overseer').check_has_workspace_template(current_workspace_name)
  local current_workspace_templates = has_current_workspace_template and require('utils.overseer').get_workspace_templates(current_workspace_name) or {}

  for _, workspace_template in ipairs(current_workspace_templates) do
    local template_relative_path = '/overseer/' .. require('constants.overseer').WORKSPACE_TEMPLATE_FOLDER_NAME .. '/' .. workspace_template
    local template_absolute_path = package.searchpath(template_relative_path, require('utils.nvim').get_config_path() .. '/lua/?.lua')

    if template_absolute_path then
      local chunk, err = loadfile(template_absolute_path)

      if chunk then
        local raw_filename = workspace_template:match('([^%.%/]+)$'):gsub('%.lua$', '')
        local clean_name = raw_filename:gsub('[%_%-]', ' ')
        local template_name = require('utils.lua').parse_title_case(clean_name)

        require('overseer').register_template {
          name = template_name,
          builder = function(params)
            local overseer = require 'overseer'
            local captured_defns = {}
            local original_new_task = overseer.new_task

            -- Intercept synchronous overseer.new_task calls so Overseer can manage the task directly
            ---@diagnostic disable-next-line: duplicate-set-field
            overseer.new_task = function(opts)
              table.insert(captured_defns, opts)
              return {
                start = function() end,
              }
            end

            local ok, result = pcall(chunk, params)

            -- Restore original overseer.new_task immediately
            overseer.new_task = original_new_task

            local noop_task = {
              cmd = { 'true' },
              components = {},
              metadata = { _noop = true },
            }

            if not ok then
              require('utils.log').error(string.format('Error executing template script %s: %s', template_name, result))
              return noop_task
            end

            if #captured_defns == 1 then
              local defn = captured_defns[1]
              defn.name = defn.name or template_name
              return defn
            elseif #captured_defns > 1 then
              for _, defn in ipairs(captured_defns) do
                original_new_task(defn):start()
              end
              return noop_task
            end

            -- Async scripts (e.g. vim.ui.select) create their own task later via overseer.new_task
            return noop_task
          end,
        }
      else
        require('utils.log').error(string.format('Failed to load template %s: %s', workspace_template, err))
      end
    else
      require('utils.log').error(string.format('Could not find template file for module %s', template_relative_path))
    end
  end
end

function M.wrap_cmd_in_headless_nvim(opts)
  if type(opts) ~= 'table' or not opts.cmd then
    return opts
  end

  local raw_cmd = opts.cmd

  -- Avoid double-wrapping tasks that are already wrapped (e.g. Task:clone())
  if type(raw_cmd) == 'table' and raw_cmd[1] == 'nvim' and raw_cmd[2] == '--headless' then
    return opts
  end

  local wrapped_opts = vim.tbl_extend('force', {}, opts)

  -- Combine cmd and args into a single list
  local full_cmd_list = {}

  if type(raw_cmd) == 'string' then
    table.insert(full_cmd_list, raw_cmd)
  elseif type(raw_cmd) == 'table' then
    for _, v in ipairs(raw_cmd) do
      table.insert(full_cmd_list, v)
    end
  end

  if wrapped_opts.args and type(wrapped_opts.args) == 'table' then
    for _, v in ipairs(wrapped_opts.args) do
      table.insert(full_cmd_list, v)
    end
  end

  -- Preserve a readable task name before replacing cmd with nvim --headless
  if not wrapped_opts.name then
    if wrapped_opts.from_template and wrapped_opts.from_template.name then
      wrapped_opts.name = wrapped_opts.from_template.name
    else
      wrapped_opts.name = table.concat(full_cmd_list, ' ')
    end
  end

  -- Clear args so Overseer does not append orphaned arguments to nvim
  wrapped_opts.args = nil

  local first_arg = full_cmd_list[1] or ''
  local lua_expr = ''

  if first_arg:match '^lua%s+' then
    lua_expr = first_arg
  else
    local full_cmd_str = table.concat(full_cmd_list, ' ')
    local escaped_cmd = full_cmd_str:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n')
    lua_expr = string.format('lua local code = os.execute("%s"); if code ~= 0 then os.exit(code > 255 and math.floor(code / 256) or 1) end', escaped_cmd)
  end

  wrapped_opts.cmd = {
    'nvim',
    '--headless',
    '-c',
    lua_expr,
    '-c',
    'qall!',
  }

  return wrapped_opts
end

return M
