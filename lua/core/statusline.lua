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
local FILE_LOCKED_ICON = '󰌾'
local FILE_MODIFIED_ICON = '●'
local FORMAT_DOS_ICON = ''
local FORMAT_MAC_ICON = ''
local GIT_BRANCH_ICON = ''
local KEYMAP_ICON = ''
local LSP_ICON = ''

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

local function segment(icon, value)
  return value ~= '' and (icon .. ' ' .. value) or ''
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
  return segment(GIT_BRANCH_ICON, escape(vim.b.git_branch or ''))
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

  return table.concat(parts, ' ')
end

local function lsp_clients()
  local names = {}

  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
    names[#names + 1] = escape(client.name)
  end

  return segment(LSP_ICON, table.concat(names, ', '))
end

local function keymap()
  local name = vim.bo.iminsert == 1 and (vim.b.keymap_name or vim.bo.keymap)
    or ''

  return segment(KEYMAP_ICON, escape(name))
end

local function filetype()
  local ft = vim.bo.filetype

  if ft == '' then
    return ''
  end

  local devicons_ok, devicons = pcall(require, 'nvim-web-devicons')

  if devicons_ok then
    local icon, icon_hl = devicons.get_icon_by_filetype(ft, {
      default = true,
    })

    if icon then
      return (icon_hl and hl(icon_hl, icon) or icon) .. ' ' .. ft
    end
  end

  return FILE_DEFAULT_ICON .. ' ' .. ft
end

local function encoding()
  local enc = vim.bo.fileencoding ~= '' and vim.bo.fileencoding
    or vim.o.encoding
  return enc ~= 'utf-8' and escape(enc) or ''
end

local function fileformat()
  return ({
    dos = FORMAT_DOS_ICON,
    mac = FORMAT_MAC_ICON,
  })[vim.bo.fileformat] or ''
end

local function mode_info()
  local mode = api.nvim_get_mode().mode
  return MODES[mode:sub(1, 1)] or { label = mode:upper(), hl = 'Other' }
end

local function mode()
  local info = mode_info()
  return hl('StatusLineMode' .. info.hl, ' ' .. info.label .. ' ')
end

local function position()
  return hl('StatusLineMode' .. mode_info().hl, ' %P %l:%02c ')
end

local function filename()
  return '%<%f'
end

local function modified()
  return vim.bo.modified and hl('DiagnosticWarn', FILE_MODIFIED_ICON) or ''
end

local function readonly()
  return vim.bo.readonly and hl('DiagnosticError', FILE_LOCKED_ICON) or ''
end

function _G.render_statusline()
  local ok, statusline = pcall(function()
    return strings.join_nonempty({
      mode(),
      git_branch(),
      diagnostics(),
      readonly(),
      -- Пихаем левее имени файла все что важнее показать чем имя файла
      filename(),
      modified(),
      '%=',
      keymap(),
      -- Он не особо нужен этот список клиентов, так как они вручную включаются
      -- lsp_clients(),
      filetype(),
      fileformat(),
      encoding(),
      position(),
    }, ' ')
  end)

  return ok and statusline or ''
end

-- %{% ... %} в отличии от %{ ... } дополнительно разбирает форматирование
vim.o.statusline = '%{%v:lua.render_statusline()%}'
