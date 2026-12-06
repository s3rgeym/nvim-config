local colors = require('utils.colors')
local join_nonempty = require('utils.common').join_nonempty

-- Показываем строку статуса, но не отображаем режим...
vim.o.laststatus = 3
vim.o.showmode = false

local api = vim.api
local severity = vim.diagnostic.severity

local PROJECT_ICON = '󰉋'
local GIT_BRANCH_ICON = ''
local LSP_ICON = ''
local KEYMAP_ICON = ''
local FILE_DEFAULT_ICON = ''
local FILEFORMAT_DOS_ICON = ''
local FILEFORMAT_MAC_ICON = ''

local DIAG_ERROR_ICON = ''
local DIAG_WARN_ICON = ''
local DIAG_INFO_ICON = ''
local DIAG_HINT_ICON = ''

local MODE_RIGHT_SEP = ''
local MODE_LEFT_SEP = ''
local SECTION_LEFT_SEP = ''
local SECTION_RIGHT_SEP = ''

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
  { severity = severity.ERROR, icon = DIAG_ERROR_ICON, hl = 'DiagnosticError' },
  { severity = severity.WARN, icon = DIAG_WARN_ICON, hl = 'DiagnosticWarn' },
  { severity = severity.INFO, icon = DIAG_INFO_ICON, hl = 'DiagnosticInfo' },
  { severity = severity.HINT, icon = DIAG_HINT_ICON, hl = 'DiagnosticHint' },
}

local function setup_highlights()
  local normal = api.nvim_get_hl(0, {
    name = 'Normal',
    link = false,
  })

  local statusline = api.nvim_get_hl(0, {
    name = 'StatusLine',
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
  -- api.nvim_set_hl(0, 'StatusLineEdgeSep', {
  --   fg = pmenusel.bg,
  --   bg = statusline.bg,
  -- })

  for name, source in pairs(MODE_HIGHLIGHTS) do
    local background = api.nvim_get_hl(0, {
      name = source,
      link = false,
    }).fg

    api.nvim_set_hl(0, 'StatusLine' .. name .. 'Mode', background and {
      fg = colors.get_more_contrast(background, normal_fg, normal_bg),
      bg = background,
      bold = true,
    } or {})

    api.nvim_set_hl(0, 'StatusLine' .. name .. 'Sep', background and {
      fg = background,
      bg = statusline.bg,
    } or {})
  end
end

setup_highlights()

local group = api.nvim_create_augroup('StatusLine', { clear = true })

api.nvim_create_autocmd('ColorScheme', {
  group = group,
  callback = setup_highlights,
})

local git_seqs = {}

api.nvim_create_autocmd({ 'BufEnter', 'DirChanged' }, {
  group = group,
  callback = function(args)
    local buf = args.buf
    local name = api.nvim_buf_get_name(buf)
    local dir = vim.fs.dirname(name)
    dir = vim.fn.isdirectory(dir) == 1 and dir or vim.fn.getcwd()

    local cur_seq = (git_seqs[buf] or 0) + 1
    git_seqs[buf] = cur_seq

    vim.system(
      { 'git', 'branch', '--show-current' },
      { text = true, cwd = dir },
      function(res)
        local branch = (res.code == 0 and res.stdout) and vim.trim(res.stdout)
          or ''

        vim.schedule(function()
          if
            cur_seq == git_seqs[buf]
            and api.nvim_buf_is_valid(buf)
            and vim.b[buf].git_branch ~= branch
          then
            vim.b[buf].git_branch = branch
            vim.cmd.redrawstatus()
          end
        end)
      end
    )
  end,
})

local function escape(value)
  return (value:gsub('%%', '%%%%'))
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
    local icon, hl = devicons.get_icon_by_filetype(ft, { default = true })
    if icon then
      -- Красим иконку в её стандартный цвет, а ft оставляем обычным текстом
      if hl then
        return ('%%#%s#%s%%* %s'):format(hl, icon, ft)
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
  if not vim.bo.fileformat or vim.bo.fileformat == 'unix' then
    return ''
  end
  return ({
    dos = FILEFORMAT_DOS_ICON,
    mac = FILEFORMAT_MAC_ICON,
  })[vim.bo.fileformat] or vim.bo.fileformat
end

local function hl(group_name, text)
  return '%#' .. group_name .. '#' .. text .. '%*'
end

local function project()
  return (' %s %s '):format(
    PROJECT_ICON,
    vim.fn.fnamemodify(vim.fn.getcwd(), ':t')
  )
end

function _G.render_statusline()
  local raw_mode = api.nvim_get_mode().mode
  local mode = MODES[raw_mode:sub(1, 1)]

  local prefix = 'StatusLine' .. (mode and mode.hl or 'Other')
  local mode_hl = prefix .. 'Mode'
  local sep_hl = prefix .. 'Sep'

  return table.concat({
    hl(mode_hl, ' ' .. (mode and mode.label or raw_mode) .. ' '),
    hl(sep_hl, MODE_RIGHT_SEP),
    ' ',
    join_nonempty({
      git_branch(),
      '%<%f%m%r',
      diagnostics(),
    }, ' ' .. hl('Comment', SECTION_LEFT_SEP) .. ' '),
    '%= ',
    join_nonempty({
      keymap(),
      lsp_clients(),
      filetype(),
      encoding(),
      fileformat(),
      '%P',
    }, ' ' .. hl('Comment', SECTION_RIGHT_SEP) .. ' '),
    ' ',
    hl(sep_hl, MODE_LEFT_SEP),
    hl(mode_hl, ' %l:%02c '),
  })
end

-- %{% ... %} в отличии от %{ ... } дополнительно разбирает форматирование
vim.o.statusline = '%{%v:lua.render_statusline()%}'
