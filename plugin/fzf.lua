-- sudo pacman -S fzf ripgrep
-- Многофункциональный плагин на основе fzf
-- Лучше задать через .fzfrc
-- vim.env.FZF_DEFAULT_OPTS = '--layout=reverse'

vim.pack.add({
  'https://github.com/nvim-tree/nvim-web-devicons',
  'https://github.com/ibhagwan/fzf-lua',
})

local fzf_lua = require('fzf-lua')

fzf_lua.setup({
  fzf_colors = true,
  colorschemes = {
    -- Игнорируем встроенные темы
    -- nvim --clean --headless -c 'lua print(table.concat(vim.fn.getcompletion("", "color"), "\n"))' -c 'qa'
    ignore_patterns = {
      '^blue$',
      '^catppuccin$', -- Теперь одноименная встроенная есть
      '^darkblue$',
      '^default$',
      '^delek$',
      '^desert$',
      '^elflord$',
      '^evening$',
      '^habamax$',
      '^industry$',
      '^koehler$',
      '^lunaperche$',
      '^morning$',
      '^murphy$',
      '^pablo$',
      '^peachpuff$',
      '^quiet$',
      '^retrobox$',
      '^ron$',
      '^shine$',
      '^slate$',
      '^sorbet$',
      '^torte$',
      '^unokai$',
      '^vim$',
      '^wildcharm$',
      '^zaibatsu$',
      '^zellner$',
    },
  },
})

fzf_lua.register_ui_select()

local map = vim.keymap.set

-- Эти сочетания бесполезны или дублируют что-то, поэтому автор fzf-lua советует
-- на них вешать вызов команд
-- дублирует k
-- map('n', '<C-p>', fzf_lua.files, { desc = 'Find Files' })
-- показывает имя файла и текущую строку
-- map('n', '<C-g>', fzf_lua.live_grep, { desc = 'Live Grep' })
-- переключение на альтернативный буфер (циклически на предыдущий)
-- map('n', '<C-^>', fzf_lua.buffers, { desc = 'Buffers' })

-- Поиск файлов
map('n', '<leader>ff', fzf_lua.files, { desc = 'Find Files' })
map('n', '<leader>fg', fzf_lua.live_grep, { desc = 'Live Grep' })
map('n', '<leader>fb', fzf_lua.buffers, { desc = 'Buffers' })
map('n', '<leader>fo', fzf_lua.oldfiles, { desc = 'Old Files' })
map('n', '<leader>fr', fzf_lua.resume, { desc = 'Resume Search' })

-- Код и диагностика
map(
  'n',
  '<leader>fs',
  fzf_lua.lsp_document_symbols,
  { desc = 'Document Symbols' }
)
map(
  'n',
  '<leader>fS',
  fzf_lua.lsp_workspace_symbols,
  { desc = 'Workspace Symbols' }
)
map(
  'n',
  '<leader>fd',
  fzf_lua.diagnostics_document,
  { desc = 'Document Diagnostics' }
)
map(
  'n',
  '<leader>fD',
  fzf_lua.diagnostics_workspace,
  { desc = 'Workspace Diagnostics' }
)

-- История и переходы
map('n', '<leader>fj', fzf_lua.jumps, { desc = 'Jumplist' })
map('n', '<leader>fq', fzf_lua.quickfix, { desc = 'Quickfix List' })

-- Инструменты Neovim
map('n', '<leader>fc', fzf_lua.commands, { desc = 'Ex Commands' })
map('n', '<leader>fk', fzf_lua.keymaps, { desc = 'Keymaps' })
map('n', '<leader>f/', fzf_lua.lgrep_curbuf, { desc = 'Search Current Buffer' })
map('n', '<leader>fu', fzf_lua.undotree, { desc = 'Undo History' })
map('n', '<leader>ft', fzf_lua.colorschemes, { desc = 'Colorschemes' })
map('n', '<leader>fH', fzf_lua.help_tags, { desc = 'Help Tags' })
map('n', '<leader>f"', fzf_lua.registers, { desc = 'Registers' })
-- <leader>fz может быть лучше? но с вопросом привычнее
map('n', '<leader>f?', fzf_lua.builtin, { desc = 'Builtin Commands' })

-- Git
map('n', '<leader>gf', fzf_lua.git_files, { desc = 'Git Files' })
map('n', '<leader>gs', fzf_lua.git_status, { desc = 'Git Status' })
map('n', '<leader>gc', fzf_lua.git_commits, { desc = 'Git Commits' })
map('n', '<leader>gC', fzf_lua.git_bcommits, { desc = 'Buffer Commits' })
map('n', '<leader>gb', fzf_lua.git_branches, { desc = 'Git Branches' })
map('n', '<leader>gB', fzf_lua.git_blame, { desc = 'Git Blame' })
map('n', '<leader>gt', fzf_lua.git_tags, { desc = 'Git Tags' })
map('n', '<leader>gS', fzf_lua.git_stash, { desc = 'Git Stash' })
map('n', '<leader>gd', fzf_lua.git_diff, { desc = 'Git Diff' })
map('n', '<leader>gh', fzf_lua.git_hunks, { desc = 'Git Hunks' })

-- Переопределение встроенных сочетаний в Neovim 0.10+
-- https://neovim.io/doc/user/lsp/#_defaults
map({ 'n', 'v' }, 'gra', fzf_lua.lsp_code_actions, { desc = 'Code Actions' })
map('n', 'grr', fzf_lua.lsp_references, { desc = 'References' })
map('n', 'gri', fzf_lua.lsp_implementations, { desc = 'Implementations' })
map('n', 'grt', fzf_lua.lsp_typedefs, { desc = 'Type Definitions' })
map('n', 'grc', fzf_lua.lsp_incoming_calls, { desc = 'Incoming Calls' })
map('n', 'grC', fzf_lua.lsp_outgoing_calls, { desc = 'Outgoing Calls' })
-- map('n', 'gO', fzf_lua.lsp_document_symbols, { desc = 'Document Symbols' })

-- Замена встроенно автодополнения файлов, которое завершается при выборе
-- сегмента пути, что не очень удобно
map('i', '<C-x><C-f>', function()
  fzf_lua.complete_file({
    cmd = 'rg --files',
    winopts = { preview = { hidden = true } },
  })
end, { silent = true, desc = 'Complete File Path' })
