local colors = require('utils.colors')
local strings = require('utils.strings')

vim.o.laststatus = 3
vim.o.showmode = false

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

local MODE_HIGHLIGHTS = {
  Normal = 'DiagnosticInfo',
  Insert = 'DiagnosticOk',
  Visual = 'Statement',
  Command = 'DiagnosticWarn',
  Replace = 'DiagnosticError',
  Other = 'DiagnosticHint',
}

local MODES = {
  n = { label = 'NORMAL', hl = 'Normal' },
  i = { label = 'INSERT', hl = 'Insert' },
  v = { label = 'VISUAL', hl = 'Visual' },
  V = { label = 'V-LINE', hl = 'Visual' },
  ['\22'] = { label = 'V-BLOCK', hl = 'Visual' },
  c = { label = 'COMMAND', hl = 'Command' },
  R = { label = 'REPLACE', hl = 'Replace' },
  t = { label = 'TERMINAL', hl = 'Other' },
}

local DIAGNOSTICS = {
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

local function escape(value)
  return (value:gsub('%%', '%%%%'))
end

local function hl(group, value)
  return '%#' .. group .. '#' .. value .. '%*'
end

local function setup_highlights()
  local normal = api.nvim_get_hl(0, {
    name = 'Normal',
    link = false,
  })

  local normal_fg = normal.fg or 0xffffff
  local normal_bg = normal.bg or 0x000000

  -- api.nvim_set_hl(0, 'StatusLineSep', { link = 'NonText' })

  for name, source in pairs(MODE_HIGHLIGHTS) do
    local background = api.nvim_get_hl(0, {
      name = source,
      link = false,
    }).fg

    api.nvim_set_hl(0, 'StatusLineMode' .. name, background and {
      fg = colors.get_more_contrast(background, normal_fg, normal_bg),
      bg = background,
      bold = true,
    } or {})
  end
end

setup_highlights()

local group = api.nvim_create_augroup('StatusLine', { clear = true })

api.nvim_create_autocmd('ColorScheme', {
  group = group,
  callback = setup_highlights,
})

local function update_git_branch(buf)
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
end

api.nvim_create_autocmd({ 'BufEnter', 'DirChanged' }, {
  group = group,
  callback = function(args)
    update_git_branch(args.buf)
  end,
})

local function git_branch()
  return strings.is_empty(vim.b.git_branch) and ''
    or (' %s %s '):format(GIT_BRANCH_ICON, escape(vim.b.git_branch))
end

local function diagnostics()
  local counts = vim.diagnostic.count(0)
  local parts = {}

  for _, item in ipairs(DIAGNOSTICS) do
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

-- local function encoding()
--   local enc = vim.bo.fileencoding ~= '' and vim.bo.fileencoding
--     or vim.o.encoding
--   return enc ~= 'utf-8' and (' ' .. escape(enc) .. ' ') or ''
-- end

local function mode_info()
  local mode = api.nvim_get_mode().mode
  return MODES[mode:sub(1, 1)] or { label = mode:upper(), hl = 'Other' }
end

local function mode()
  local info = mode_info()
  return hl('StatusLineMode' .. info.hl, ' ' .. info.label .. ' ')
end

local function linecol()
  return hl('StatusLineMode' .. mode_info().hl, ' %l:%02c ')
end

local function filename()
  -- %f — путь, как он был передан при открытии, %t — только имя, %F — полный путь
  -- %< — точка, с которой строка обрезается, если не хватает ширины
  local bo = vim.bo
  local parts = { ' %<%f' }

  if bo.modified then
    parts[#parts + 1] = hl('DiagnosticWarn', ' ' .. MODIFIED_ICON)
  end

  if bo.readonly or not bo.modifiable then
    parts[#parts + 1] = hl('DiagnosticError', ' ' .. READONLY_ICON)
  end

  parts[#parts + 1] = ' '

  return table.concat(parts)
end

local function position()
  return ' %P '
end

function _G.render_statusline()
  -- local ok, statusline = pcall(function()
  return table.concat({
    mode(),
    git_branch(),
    filename(),
    diagnostics(),
    '%=',
    keymap(),
    -- Он не особо нужен этот список клиентов, так как они вручную включаются
    lsp_clients(),
    filetype(),
    position(),
    linecol(),
  })
  -- end)

  -- return ok and statusline or ''
end

-- %{% ... %} в отличии от %{ ... } дополнительно разбирает форматирование
vim.o.statusline = '%{%v:lua.render_statusline()%}'
