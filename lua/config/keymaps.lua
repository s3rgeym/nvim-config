-- Alt + стрелки, f, g, h, j, k, l используются в Zellij, поэтому такие
-- сочетания не используются, хотя Alt+j/k ьыло привычно до новых версий Z-j
-- Также по возможности следует избегать односимвольных сочетаний с `<leader>`, поскольку
-- они могут понадобиться в качестве префиксов для других сочетаний.
-- На стрелки и табы в режиме вставки лучше ничего не вешать, так как сломается
-- автодополнение
-- В Neovim по умолчанию noremap = true, т.е. только встроенные сочетания будут работать в rhs
-- Это позволяет избежать рекурсии
-- silent = true подавляет вывод команд в строку сообщений.
-- Он нужен для vim-команд (строки, нач-ся с `:`, `<Cmd>`)
-- Не нужен для vim.cmd.* и там где есть интерактив и важен вывод.
-- Нужно всегда x использовать вместо v
-- x - Visual, т.е. визуальный режим, только выделение
-- v - Visual + Select. В Select выделение заменяется на вводимые символы
-- https://medium.com/unixification/must-have-neovim-keymaps-51c283394070
-- https://www.reddit.com/r/neovim/comments/1h7f0bz/share_your_coolest_keymap/

-- Иногда так делают и вызвают потом map.set
-- local map = vim.keymap
local map = vim.keymap.set

-- Общие сочетания
map('n', '<leader>w', vim.cmd.write, { desc = 'Save' })
-- <C-w>q немного неудобнее
map('n', '<leader>q', vim.cmd.quit, { desc = 'Quit' })

-- Сочетание для выбора всего текста не нужно
-- <C-a> я использую для увеличения версии пакета, а <leader>a любят в
-- плагинах
-- map('n', 'g<C-a>', 'ggVG', { desc = 'Select all' })
-- Как альтернативу Ctrl можно использовать Alt
-- map('n', '<A-a>', 'ggVG', { desc = 'Select all' })
map('n', '<leader>a', 'ggVG', { desc = 'Select all' })
-- gA свободно в неовим, в обычном вим оно делает почти то же самое, что и ga
-- ga же показывает коды символов под курсором и фактически бесполезен
-- map('n', 'ga', 'ggVG', { desc = 'Select all' })
-- В helix % используется для выбора всего текста, в вим это сочетание занято
-- map('n', '<leader>%', 'ggVG', { desc = 'Select all' })

-- <C-w>c
-- map('n', '<leader>bc', vim.cmd.close, { desc = 'Close buffer' })
-- В Neovim никаких сочетаний нет для Escape в нормальном режиме
map('n', '<Esc>', '<cmd>noh<cr>', { desc = 'Clear highlights' })

-- Редактирование текста
-- Вставить из буфера обмена без перезаписи регистра
-- при выделении и нажатии p, выделенный текст сохранится в регистр
map('x', '<leader>p', [["_dP]], { desc = 'Paste without overwriting register' })
map({ 'n', 'v' }, '<leader>d', '"_d', { desc = 'Delete without register' })
map(
  'n',
  '<leader>y',
  '<Cmd>%y+<CR>',
  { desc = 'Yank entire file to system clipboard' }
)

-- Буферы
-- H/L переходят по буферам вместо верха/низа экрана
-- map('n', 'H', vim.cmd.bprev, { desc = 'Previous buffer' })
-- map('n', 'L', vim.cmd.bnext, { desc = 'Next buffer' })
map('n', '<Tab>', vim.cmd.bnext, { desc = 'Next buffer' })
map('n', '<S-Tab>', vim.cmd.bprev, { desc = 'Previous buffer' })

-- Нужно придерживаться правила, согласно которому первая буква после <leader> — namespace,
-- а вторая — действие. Например: <leader>b — Buffers, <leader>bd — Delete buffer.
map('n', '<leader>bd', function()
  -- `:bprev | bd` # не удаляет единственный буфер
  local buf = vim.api.nvim_get_current_buf()
  -- Если предыдущего буфера нет, то выполнение не останавливается
  vim.cmd('bprevious')
  vim.api.nvim_buf_delete(buf, {})
end, { desc = 'Delete buffer' })
map(
  'n',
  '<leader>bo',
  '<cmd>%bd <bar> e # <bar> bd #<cr>',
  { desc = 'Delete other buffers' }
)

-- Окна
-- Ctrl+l с версии 0.13 используется для очистки мультикурсоров
map('n', '<C-Left>', '<C-w>h', { desc = 'Left window' })
map('n', '<C-Down>', '<C-w>j', { desc = 'Lower window' })
map('n', '<C-Up>', '<C-w>k', { desc = 'Upper window' })
map('n', '<C-Right>', '<C-w>l', { desc = 'Right window' })

-- Терминал
map('t', '<C-Left>', '<cmd>wincmd h<CR>', { desc = 'Left window' })
map('t', '<C-Down>', '<cmd>wincmd j<CR>', { desc = 'Lower window' })
map('t', '<C-Up>', '<cmd>wincmd k<CR>', { desc = 'Upper window' })
map('t', '<C-Right>', '<cmd>wincmd l<CR>', { desc = 'Right window' })

-- Изменение размера окна
map('n', '<C-S-Up>', '<cmd>resize +2<cr>', { desc = 'Increase window height' })
map(
  'n',
  '<C-S-Down>',
  '<cmd>resize -2<cr>',
  { desc = 'Decrease window height' }
)
map(
  'n',
  '<C-S-Left>',
  '<cmd>vertical resize -2<cr>',
  { desc = 'Decrease window width' }
)
map(
  'n',
  '<C-S-Right>',
  '<cmd>vertical resize +2<cr>',
  { desc = 'Increase window width' }
)

-- Для них уже есть <C-w>s и <C-w>v
-- Я по привычке раньше эти сочетания пихал
-- map('n', '<leader>h', vim.cmd.split, { desc = 'Horizontal split' })
-- map('n', '<leader>v', vim.cmd.vsplit, { desc = 'Vertical split' })

-- Вкладки
for i = 1, 8 do
  map('n', '<a-' .. i .. '>', i .. 'gt', { desc = 'Go to tab ' .. i })
end

map('n', '<A-9>', vim.cmd.tablast, { desc = 'Go to last tab' })
map('n', '<leader>tn', vim.cmd.tabnew, { desc = 'New tab' })
map('n', '<leader>tc', vim.cmd.tabclose, { desc = 'Close tab' })
map('n', '<leader>to', vim.cmd.tabonly, { desc = 'Close other tabs' })
map('n', '<leader>tm', '<cmd>tabmove<Space>', { desc = 'Move tab' })

-- Перемещение курсора по "обернутым" строкам
map('n', 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map('n', 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
map(
  { 'n', 'x' },
  '<Down>',
  "v:count == 0 ? 'gj' : '<Down>'",
  { expr = true, silent = true }
)
map(
  { 'n', 'x' },
  '<Up>',
  "v:count == 0 ? 'gk' : '<Up>'",
  { expr = true, silent = true }
)
-- Ломает выбор стрелками в меню автодополнения
-- map('i', '<Down>', '<C-o>gj', { silent = true })
-- map('i', '<Up>', '<C-o>gk', { silent = true })

-- Перемещение строк
map('x', 'K', ":m '<-2<CR>gv=gv", {
  desc = 'Move selection up',
  silent = true,
})
map('x', 'J', ":m '>+1<CR>gv=gv", {
  desc = 'Move selection down',
  silent = true,
})

-- Отступы
-- Это сочетание не будет работать, так как на Shift-Tab вешают выбор предыдущего элемента из списка
-- map('i', '<S-Tab>', '<C-d>', { desc = 'Outdent line' })
map('v', '>', '>gv', { desc = 'Indent' })
map('v', '<', '<gv', { desc = 'Outdent' })
-- От табов нужно отвыкать, но для кого-то привычнее
-- map('v', '<Tab>', '>gv', { desc = 'Indent' })
-- map('v', '<S-Tab>', '<gv', { desc = 'Outdent' })

-- Переход к help по Enter
-- map('n', '<cr>', '<C-]>', { desc = 'Help' })

-- Search and replace
-- :args выводит список переданных файлов через командную строку, а так же через
-- эту команду можно открывать файлы, подменяя этот список, например, для
-- массовой замены в файлах определенного типа:
-- args **/*.py | :argdo %s/\<old\>/new/g | update
-- Для  уже открытых буфферов можно использовать :bufdo, :argdo работает только
-- с файлами-аргументами
map(
  'n',
  '<leader>sr',
  ':%s/\\<<C-r><C-w>\\>//g<Left><Left>',
  { desc = 'Replace word under cursor' }
)

map(
  'v',
  -- '<leader>sr',
  -- <C-r> ничем не занят
  -- R в Visual бесполезно, можно и на него повесить
  '<C-r>',
  [["hy:%s/<C-r>h//g<Left><Left>]],
  { desc = 'Replace selection' }
)

-- Запуск текущего файла
map(
  'n',
  '<leader>rr',
  '<cmd>update<bar>!%:p<cr>',
  { desc = 'Run current file' }
)

-- Neovim
map(
  'n',
  '<leader>ev',
  '<cmd>edit $MYVIMRC<cr>',
  { desc = 'Edit Neovim config' }
)

-- В neovim 0.13 появится для этого ZR
-- map('n', '<leader>R', vim.cmd.restart, { desc = 'Restart Neovim' })

-- Диагностика
-- <C-w>d
-- map(
--   'n',
--   'gl',
--   vim.diagnostic.open_float,
--   { desc = 'Show diagnostics in float' }
-- )
map(
  'n',
  '<leader>lq',
  vim.diagnostic.setqflist,
  { desc = 'View all diagnostics in quickfix list' }
)

-- Доп сочетания для quickfix
map('n', '<leader>co', '<cmd>copen<CR>', { desc = 'Open quickfix' })

-- Сессии
map('n', '<leader>ss', '<Cmd>mksession!<cr>', { desc = 'Save session' })
map('n', '<leader>sl', '<Cmd>source Session.vim<cr>', { desc = 'Load session' })

-- Работа с директориями
-- map('n', '-', '<Plug>(nvim-dir-up)', { desc = 'Open parent directory' })

map('n', '<leader>cd', function()
  local dir = vim.fn.expand('%:p:h')
  vim.cmd.bcd(vim.fn.fnameescape(dir))
end, { desc = 'Set buffer CWD to current file directory' })

-- Прочее
map('n', '<leader>tw', '<cmd>set wrap!<CR>', { desc = 'Toggle wrap' })
