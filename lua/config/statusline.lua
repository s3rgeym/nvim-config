local api = vim.api
local severity = vim.diagnostic.severity

local DIAGNOSTIC_ERROR_ICON = ''
local DIAGNOSTIC_HINT_ICON = ''
local DIAGNOSTIC_INFO_ICON = ''
local DIAGNOSTIC_WARN_ICON = ''
local FILE_DEFAULT_ICON = ''
local GIT_BRANCH_ICON = ''
local KEYMAP_ICON = ''
local LSP_ICON = ''
local MODIFIED_ICON = '●'
local READONLY_ICON = '󰌾'
-- local LINE_NUMBER_ICON = ''

local function escape(value)
  return (value:gsub('%%', '%%%%'))
end

local function hl(group, value)
  return '%#' .. group .. '#' .. value .. '%*'
end

local group = api.nvim_create_augroup('StatusLine', { clear = true })

api.nvim_create_autocmd({ 'BufEnter', 'DirChanged' }, {
  group = group,
  callback = function(args)
    local buf = args.buf
    local name = api.nvim_buf_get_name(buf)
    local dir = vim.fs.dirname(name)
    dir = vim.fn.isdirectory(dir) == 1 and dir or vim.fn.getcwd()

    local seq = (vim.b[buf].git_branch_seq or 0) + 1
    vim.b[buf].git_branch_seq = seq

    vim.system({ 'git', 'branch', '--show-current' }, {
      text = true,
      cwd = dir,
    }, function(result)
      local branch = result.code == 0 and vim.trim(result.stdout) or ''

      vim.schedule(function()
        if
          api.nvim_buf_is_valid(buf)
          and vim.b[buf].git_branch_seq == seq
          and vim.b[buf].git_branch ~= branch
        then
          vim.b[buf].git_branch = branch
          vim.cmd.redrawstatus()
        end
      end)
    end)
  end,
})

local function git_branch()
  return (vim.b.git_branch and vim.b.git_branch ~= '')
      and (' %s %s '):format(GIT_BRANCH_ICON, escape(vim.b.git_branch))
    or ''
end

local function diagnostics()
  local severeties = {
    {
      severity = severity.ERROR,
      icon = DIAGNOSTIC_ERROR_ICON,
      hl = 'DiagnosticError',
    },
    {
      severity = severity.WARN,
      icon = DIAGNOSTIC_WARN_ICON,
      hl = 'DiagnosticWarn',
    },
    {
      severity = severity.INFO,
      icon = DIAGNOSTIC_INFO_ICON,
      hl = 'DiagnosticInfo',
    },
    {
      severity = severity.HINT,
      icon = DIAGNOSTIC_HINT_ICON,
      hl = 'DiagnosticHint',
    },
  }
  local counts = vim.diagnostic.count(0)
  local parts = {}

  for _, item in ipairs(severeties) do
    local count = counts[item.severity] or 0

    if count > 0 then
      parts[#parts + 1] = hl(item.hl, item.icon .. ' ' .. count)
    end
  end

  return #parts > 0 and (' ' .. table.concat(parts, ' ') .. ' ') or ''
end

local function lsp_clients()
  local names = {}

  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
    names[#names + 1] = escape(client.name)
  end

  if #names == 0 then
    return ''
  end

  return (' %s %s '):format(LSP_ICON, table.concat(names, ', '))
end

local function keymap()
  local name = vim.bo.iminsert == 1 and (vim.b.keymap_name or vim.bo.keymap)
    or ''

  return name ~= '' and (' %s %s '):format(KEYMAP_ICON, escape(name)) or ''
end

local function filetype()
  local ft = vim.bo.filetype
  if ft == '' then
    return ''
  end

  local icon, icon_hl = FILE_DEFAULT_ICON, nil

  local ok, devicons = pcall(require, 'nvim-web-devicons')
  if ok then
    local dev_icon, dev_hl =
      devicons.get_icon_by_filetype(ft, { default = true })
    if dev_icon then
      icon, icon_hl = dev_icon, dev_hl
    end
  end

  if icon_hl then
    icon = hl(icon_hl, icon)
  end

  return (' %s %s '):format(icon, escape(ft))
end

local function filename()
  -- %f — путь, как он был передан при открытии, %t — только имя, %F — полный путь
  -- %< — точка, с которой строка обрезается, если не хватает ширины
  local bo = vim.bo

  local modified = bo.modified and ' ' .. hl('DiagnosticWarn', MODIFIED_ICON)
    or ''
  local readonly = (bo.readonly or not bo.modifiable)
      and ' ' .. hl('DiagnosticError', READONLY_ICON)
    or ''

  return ' %<%f' .. modified .. readonly .. ' '
end

local function encoding()
  local enc = vim.bo.fileencoding ~= '' and vim.bo.fileencoding
    or vim.o.encoding
  local fmt = vim.bo.fileformat ~= '' and vim.bo.fileformat or vim.o.fileformat
  return string.format(' %s[%s] ', enc, fmt)
end

local function position()
  return ' %P %l:%02c '
end

function _G.render_statusline()
  -- local ok, statusline = pcall(function()
  return table.concat({
    git_branch(),
    filename(),
    diagnostics(),
    '%=',
    keymap(),
    -- Он не особо нужен этот список клиентов, так как они вручную включаются
    lsp_clients(),
    filetype(),
    encoding(),
    position(),
  })
  -- end)

  -- return ok and statusline or ''
end

-- %{% ... %} в отличии от %{ ... } дополнительно разбирает форматирование
vim.o.statusline = '%{%v:lua.render_statusline()%}'
