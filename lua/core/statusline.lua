local colors = require('utils.colors')
local format = require('utils.format')

-- Показываем строку статуса, но не отображаем режим...
vim.o.laststatus = 3
vim.o.showmode = false

local api = vim.api
local severity = vim.diagnostic.severity

local GIT_BRANCH_ICON = ''
-- local LSP_ICON = ''
local LSP_ICON = ''
local KEYMAP_ICON = ''
local FILE_DEFAULT_ICON = ''
local FORMAT_DOS_ICON = ''
local FORMAT_MAC_ICON = ''

local DIAGNOSTIC_ERROR_ICON = ''
local DIAGNOSTIC_WARN_ICON = ''
local DIAGNOSTIC_INFO_ICON = ''
local DIAGNOSTIC_HINT_ICON = ''

local SECTION_SEP = '│'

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

local function setup_highlights()
  local normal = api.nvim_get_hl(0, {
    name = 'Normal',
    link = false,
  })

  -- local pmenusel = api.nvim_get_hl(0, {
  --   name = 'PmenuSel',
  --   link = false,
  -- })

  local normal_fg = normal.fg or 0xffffff
  local normal_bg = normal.bg or 0x000000

  -- api.nvim_set_hl(0, 'StatusLineBranch', { link = 'PmenuSel' })
  -- api.nvim_set_hl(0, 'StatusLinePosition', { link = 'PmenuSel' })

  api.nvim_set_hl(0, 'StatusLineSep', { link = 'NonText' })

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

  vim.system(
    { 'git', 'branch', '--show-current' },
    { text = true, cwd = dir },
    function(res)
      local branch = (res.code == 0 and res.stdout) and vim.trim(res.stdout)
        or ''

      vim.schedule(function()
        if api.nvim_buf_is_valid(buf) and vim.b[buf].git_branch_seq == seq then
          if vim.b[buf].git_branch ~= branch then
            vim.b[buf].git_branch = branch
            vim.cmd.redrawstatus()
          end
        end
      end)
    end
  )
end

api.nvim_create_autocmd({ 'BufEnter', 'DirChanged' }, {
  group = group,
  callback = function(args)
    update_git_branch(args.buf)
  end,
})

local function escape(value)
  return (value:gsub('%%', '%%%%'))
end

local function hl(group_name, text)
  return '%#' .. group_name .. '#' .. text .. '%*'
end

local function git_branch()
  local name = vim.b.git_branch or ''
  return name ~= '' and ('%s %s'):format(GIT_BRANCH_ICON, escape(name)) or ''
end

local function diagnostics()
  local counts = vim.diagnostic.count(0)
  local parts = {}

  for _, item in ipairs(DIAGNOSTICS) do
    local count = counts[item.severity] or 0

    if count > 0 then
      parts[#parts + 1] = ('%%#%s#%s %d%%*'):format(item.hl, item.icon, count)
    end
  end

  return table.concat(parts, ' ')
end

local function lsp_clients()
  local names = {}

  for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
    names[#names + 1] = escape(client.name)
  end

  return #names > 0 and ('%s %s'):format(LSP_ICON, table.concat(names, ', '))
    or ''
end

local function keymap()
  local name = vim.bo.iminsert == 1 and (vim.b.keymap_name or vim.bo.keymap)
    or ''
  return name ~= '' and ('%s %s'):format(KEYMAP_ICON, escape(name)) or ''
end

local function filetype()
  local ft = vim.bo.filetype
  if ft == '' then
    return ''
  end
  -- Если установлен nvim-web-devicons, можно подставить реальную иконку файла:
  local ok, devicons = pcall(require, 'nvim-web-devicons')
  if ok then
    local icon, icon_hl = devicons.get_icon_by_filetype(ft, { default = true })
    if icon then
      -- Красим иконку в её стандартный цвет, а ft оставляем обычным текстом
      if icon_hl then
        return ('%%#%s#%s%%* %s'):format(icon_hl, icon, ft)
      end
      return ('%s %s'):format(icon, ft)
    end
  end
  return ('%s %s'):format(FILE_DEFAULT_ICON, ft)
end

local function encoding()
  local enc = (vim.bo.fileencoding ~= '' and vim.bo.fileencoding)
    or vim.o.encoding
  if enc == 'utf-8' then
    return ''
  end
  return escape(enc)
end

local function fileformat()
  return ({
    -- unix = FORMAT_UNIX_ICON,
    dos = FORMAT_DOS_ICON,
    mac = FORMAT_MAC_ICON,
  })[vim.bo.fileformat] or ''
end

function _G.render_statusline()
  local raw_mode = api.nvim_get_mode().mode
  local mode_info = MODES[raw_mode:sub(1, 1)]
  local mode_hl = 'StatusLineMode' .. (mode_info and mode_info.hl or 'Other')
  local mode_label = mode_info and mode_info.label or raw_mode
  local mode = hl(mode_hl, ' ' .. mode_label .. ' ')
  local position = hl(mode_hl, ' %l:%02c ')
  local sep = ' ' .. hl('StatusLineSep', SECTION_SEP) .. ' '

  local left = format.join_nonempty({
    git_branch(),
    '%<%f%m%r',
    diagnostics(),
  }, sep)

  local right = format.join_nonempty({
    keymap(),
    lsp_clients(),
    filetype(),
    encoding(),
    fileformat(),
    '%P',
  }, sep)

  return table.concat({ mode, ' ', left, '%= ', right, ' ', position })
end

-- %{% ... %} в отличии от %{ ... } дополнительно разбирает форматирование
vim.o.statusline = '%{%v:lua.render_statusline()%}'
