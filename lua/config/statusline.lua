local api = vim.api
local severity = vim.diagnostic.severity

local function escape(value)
  return (value:gsub('%%', '%%%%'))
end

local function hl(group, value)
  return '%#' .. group .. '#' .. value .. '%*'
end

-- clear=true нужен чтобы при рестатре, команды не добавились повторно
local group = api.nvim_create_augroup('StatusLine', { clear = true })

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
  local enc = vim.bo.fileencoding ~= '' and vim.bo.fileencoding
    or vim.o.encoding
  local icon = ({
    unix = '\u{f17c}', -- nf-fa-linux
    dos = '\u{e70f}', -- nf-dev-windows
    mac = '\u{f179}', -- nf-fa-apple
  })[vim.bo.fileformat] or vim.bo.fileformat
  return string.format(' %s %s ', enc, icon)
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

  return (' \u{f013} %s '):format(table.concat(names, ', '))
end

local function join_nonempty(parts, sep)
  local res = {}
  for _, part in ipairs(parts) do
    if part and part ~= '' then
      table.insert(res, tostring(part))
    end
  end
  return table.concat(res, sep)
end

function _G.render_statusline()
  local left = join_nonempty({
    git_branch(),
    python_venv(),
    ' %<%f%r%m ',
    diagnostics(),
  }, '\u{e0b1}')

  local right = join_nonempty({
    keymap(),
    lsp_clients(),
    filetype(),
    encoding(),
    ' %l:%02c %P ',
  }, '\u{e0b3}')

  return left .. '%=' .. right
end

-- %{% ... %} в отличии от %{ ... } дополнительно разбирает форматирование
vim.o.statusline = '%{%v:lua.render_statusline()%}'
