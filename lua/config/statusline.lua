local api = vim.api

local function escape(value)
  return (value:gsub('%%', '%%%%'))
end

local function hl(group, value)
  return '%#' .. group .. '#' .. value .. '%*'
end

local function relative_luminance(color)
  local function channel(shift)
    local c = math.floor(color / shift) % 0x100 / 255
    if c <= 0.03928 then
      return c / 12.92
    end
    return ((c + 0.055) / 1.055) ^ 2.4
  end

  local r = channel(0x10000)
  local g = channel(0x100)
  local b = channel(0x1)

  return 0.2126 * r + 0.7152 * g + 0.0722 * b
end

local function contrast_ratio(c1, c2)
  local l1 = relative_luminance(c1)
  local l2 = relative_luminance(c2)
  local lighter = math.max(l1, l2)
  local darker = math.min(l1, l2)
  return (lighter + 0.05) / (darker + 0.05)
end

local function get_more_contrast(background, color1, color2)
  return contrast_ratio(background, color1)
        >= contrast_ratio(background, color2)
      and color1
    or color2
end

-- clear=true нужен чтобы при рестатре, команды не добавились повторно
local group = api.nvim_create_augroup('StatusLine', { clear = true })

local function setup_highlights()
  local hihglights = {
    StlModeNormal = 'DiagnosticOk',
    StlModeInsert = 'DiagnosticInfo',
    StlModeVisual = 'Statement',
    StlModeReplace = 'DiagnosticError',
    StlModeCommand = 'DiagnosticWarn',
    StlModeOther = 'DiagnosticHint',
  }

  local normal = api.nvim_get_hl(0, { name = 'Normal', link = false })

  for name, source in pairs(hihglights) do
    local background = api.nvim_get_hl(0, { name = source, link = false }).fg

    api.nvim_set_hl(0, name, {
      bold = true,
      fg = get_more_contrast(
        background,
        normal.fg or 0xffffff,
        normal.bg or 0x000000
      ),
      bg = background,
    })
  end
end

setup_highlights()

api.nvim_create_autocmd('ColorScheme', {
  group = group,
  callback = setup_highlights,
})

api.nvim_create_autocmd({ 'BufEnter', 'DirChanged' }, {
  group = group,
  callback = function(args)
    local buf = args.buf
    local name = api.nvim_buf_get_name(buf)
    local dir = vim.fs.dirname(name)

    if vim.fn.isdirectory(dir) == 0 then
      vim.b[buf].git_branch = ''
      return
    end

    local cur = (vim.b[buf].git_branch_seq or 0) + 1
    vim.b[buf].git_branch_seq = cur

    vim.system({ 'git', 'branch', '--show-current' }, {
      text = true,
      cwd = dir,
    }, function(result)
      local branch = result.code == 0 and vim.trim(result.stdout) or ''

      vim.schedule(function()
        if
          api.nvim_buf_is_valid(buf)
          and vim.b[buf].git_branch_seq == cur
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
      and (' \u{e725} %s '):format(escape(vim.b.git_branch))
    or ''
end

local function diagnostics()
  local counts = vim.diagnostic.count(0)
  local err = counts[vim.diagnostic.severity.ERROR] or 0
  local warn = counts[vim.diagnostic.severity.WARN] or 0

  local parts = {}
  if err > 0 then
    table.insert(parts, hl('DiagnosticError', '\u{f00d} ' .. err))
  end
  if warn > 0 then
    table.insert(parts, hl('DiagnosticWarn', '\u{f071} ' .. warn))
  end

  return #parts > 0 and (' ' .. table.concat(parts, ' ') .. ' ') or ''
end

local function keymap()
  -- Можно исп-ть vim.bo.keymap, кот. возвращает что-то типа russian-jcukenwin
  return vim.bo.iminsert == 1 and (' \u{f11c} %s '):format(vim.b.keymap_name)
    or ''
end

local function filetype()
  return (vim.bo.filetype and vim.bo.filetype ~= '')
      and string.format(' %s ', vim.bo.filetype)
    or ''
end

local function encoding()
  local icon = ({
    unix = '\u{f17c}', -- nf-fa-linux
    dos = '\u{e70f}', -- nf-dev-windows
    mac = '\u{f179}', -- nf-fa-apple
  })[vim.bo.fileformat] or vim.bo.fileformat
  local enc = vim.bo.fileencoding ~= '' and vim.bo.fileencoding
    or vim.o.encoding
  return string.format(' %s %s ', icon, enc)
end

local function python_venv()
  if vim.bo.filetype ~= 'python' then
    return ''
  end

  local venv = vim.env.VIRTUAL_ENV or vim.env.CONDA_DEFAULT_ENV
  return (venv and venv ~= '')
      and (' \u{e73c} %s '):format(vim.fn.fnamemodify(venv, ':t'))
    or ''
end

local function lsp_clients()
  local clients = vim.lsp.get_clients({ bufnr = 0 })
  if #clients == 0 then
    return ''
  end

  local names = {}
  for _, client in ipairs(clients) do
    table.insert(names, client.name)
  end

  return string.format(' \u{f013} %s ', table.concat(names, ', '))
end

local function mode_info()
  local modes = {
    n = { label = 'NORMAL', hl_group = 'StlModeNormal' },
    i = { label = 'INSERT', hl_group = 'StlModeInsert' },
    v = { label = 'VISUAL', hl_group = 'StlModeVisual' },
    V = { label = 'V-LINE', hl_group = 'StlModeVisual' }, -- Shift-V
    ['\22'] = { label = 'V-BLOCK', hl_group = 'StlModeVisual' }, -- Ctrl-V (Visual block)
    R = { label = 'REPLACE', hl_group = 'StlModeReplace' },
    c = { label = 'COMMAND', hl_group = 'StlModeCommand' },
    t = { label = 'TERMINAL', hl_group = 'StlModeOther' },
  }
  local m = vim.api.nvim_get_mode().mode
  return modes[m:sub(1, 1)] or { label = m:upper(), hl_group = 'StlModeOther' }
end

local function mode(info)
  return hl(info.hl_group, string.format(' %s ', info.label))
end

local function position(hl_group)
  return hl(hl_group, ' %l:%02c ')
end

local function filename()
  local modified = vim.bo.modified and hl('DiagnosticWarn', ' ●') or ''
  local readonly = vim.bo.readonly and hl('DiagnosticError', ' \u{f023}') or ''
  return ' %<%f' .. modified .. readonly .. ' '
end

-- local function join_nonempty(parts, sep)
--   local res = {}
--   for _, part in ipairs(parts) do
--     if part and part ~= '' then
--       table.insert(res, tostring(part))
--     end
--   end
--   return table.concat(res, sep)
-- end

function _G.render_statusline()
  local info = mode_info()
  return table.concat({
    mode(info),
    git_branch(),
    python_venv(),
    filename(),
    diagnostics(),
    '%=',
    keymap(),
    lsp_clients(),
    filetype(),
    encoding(),
    ' %P ',
    position(info.hl_group),
  })
end

-- %{% ... %} в отличии от %{ ... } дополнительно разбирает форматирование
vim.o.statusline = '%{%v:lua.render_statusline()%}'
