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
      and ('[%s]'):format(escape(vim.b.git_branch))
    or ''
end

local function diagnostics()
  local severety_hl = {
    [severity.ERROR] = 'DiagnosticError',
    [severity.WARN] = 'DiagnosticWarn',
    [severity.INFO] = 'DiagnosticInfo',
    [severity.HINT] = 'DiagnosticHint',
  }

  local counts = vim.diagnostic.count(0)
  local parts = {}

  for level, hl_group in ipairs(severety_hl) do
    local count = counts[level]
    if count and count > 0 then
      parts[#parts + 1] = hl(hl_group, tostring(count))
    end
  end

  return table.concat(parts, ' ')
end

local function keymap()
  -- Можно исп-ть vim.bo.keymap, кот. возвращает что-то типа russian-jcukenwin
  return vim.bo.iminsert == 1 and vim.b.keymap_name or ''
end

local function encoding()
  local enc = vim.bo.fileencoding ~= '' and vim.bo.fileencoding
    or vim.o.encoding
  local fmt = vim.bo.fileformat ~= '' and vim.bo.fileformat or vim.o.fileformat
  return ('%s[%s]'):format(enc, fmt)
end

local function join_nonempty(items, sep)
  local parts = {}
  for _, v in ipairs(items) do
    if v and v ~= '' then
      parts[#parts + 1] = v
    end
  end
  return table.concat(parts, sep)
end

function _G.render_statusline()
  return join_nonempty({
    git_branch(),
    '%<%f%r%m',
    diagnostics(),
    '%=',
    keymap(),
    vim.bo.filetype,
    encoding(),
    '%l:%02c %P',
  }, ' ')
end

-- %{% ... %} в отличии от %{ ... } дополнительно разбирает форматирование
vim.o.statusline = '%{%v:lua.render_statusline()%}'
