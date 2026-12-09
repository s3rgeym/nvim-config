-- sudo pacman -S fzf ripgrep
-- Многофункциональный плагин на основе fzf
-- Лучше задать через .fzfrc
-- vim.env.FZF_DEFAULT_OPTS = '--layout=reverse'

vim.pack.add({
  'https://github.com/nvim-tree/nvim-web-devicons',
  'https://github.com/ibhagwan/fzf-lua',
})

local fzf = require('fzf-lua')

fzf.setup({
  fzf_colors = true,
  colorschemes = {
    -- Игнорируем встроенные темы
    -- nvim --clean --headless -c 'lua print(table.concat(vim.fn.getcompletion("", "color"), "\n"))' -c 'qa'
    -- ignore_patterns = {
    --   '^blue$',
    --   '^catppuccin$', -- Теперь одноименная встроенная есть
    --   '^darkblue$',
    --   '^default$',
    --   '^delek$',
    --   '^desert$',
    --   '^elflord$',
    --   '^evening$',
    --   '^habamax$',
    --   '^industry$',
    --   '^koehler$',
    --   '^lunaperche$',
    --   '^morning$',
    --   '^murphy$',
    --   '^pablo$',
    --   '^peachpuff$',
    --   '^quiet$',
    --   '^retrobox$',
    --   '^ron$',
    --   '^shine$',
    --   '^slate$',
    --   '^sorbet$',
    --   '^torte$',
    --   '^unokai$',
    --   '^vim$',
    --   '^wildcharm$',
    --   '^zaibatsu$',
    --   '^zellner$',
    -- },
  },
})

fzf.register_ui_select()

local map = vim.keymap.set

-- Эти сочетания бесполезны или дублируют что-то, поэтому автор fzf-lua советует
-- на них вешать вызов команд
-- дублирует k
-- map('n', '<C-p>', fzf_lua.files, { desc = 'Find Files' })
-- показывает имя файла и текущую строку
-- map('n', '<C-g>', fzf_lua.live_grep, { desc = 'Live Grep' })
-- переключение на альтернативный буфер (циклически на предыдущий)
-- map('n', '<C-^>', fzf_lua.buffers, { desc = 'Buffers' })
map('n', '<leader>ff', fzf.files, { desc = 'Find Files' })
map('n', '<leader>fg', fzf.live_grep, { desc = 'Live Grep' })
map('n', '<leader>fb', fzf.buffers, { desc = 'Buffers' })

map('n', '<leader>f?', fzf.builtin, { desc = 'Builtin Commands' })
map('n', '<leader>fH', fzf.help_tags, { desc = 'Help Tags' })
map('n', '<leader>fR', fzf.registers, { desc = 'Registers' })
map('n', '<leader>fc', fzf.commands, { desc = 'Ex Commands' })
map('n', '<leader>fh', fzf.history, { desc = 'History' })
map('n', '<leader>fj', fzf.jumps, { desc = 'Jumplist' })
map('n', '<leader>fk', fzf.keymaps, { desc = 'Keymaps' })
map('n', '<leader>fl', fzf.lgrep_curbuf, { desc = 'Search Current Buffer' })
map('n', '<leader>fo', fzf.oldfiles, { desc = 'Old Files' })
map('n', '<leader>fq', fzf.quickfix, { desc = 'Quickfix List' })
map('n', '<leader>fr', fzf.resume, { desc = 'Resume Search' })
map('n', '<leader>ft', fzf.colorschemes, { desc = 'Themes' })
map('n', '<leader>fu', fzf.undotree, { desc = 'Undo History' })

-- Переопределение встроенных сочетаний в Neovim 0.10+
-- https://neovim.io/doc/user/lsp/#_defaults
map({ 'n', 'v' }, 'gra', fzf.lsp_code_actions, { desc = 'Code Actions' })
map('n', 'grr', fzf.lsp_references, { desc = 'References' })
map('n', 'gri', fzf.lsp_implementations, { desc = 'Implementations' })
map('n', 'grt', fzf.lsp_typedefs, { desc = 'Type Definitions' })
map('n', 'grc', fzf.lsp_incoming_calls, { desc = 'Incoming Calls' })
map('n', 'grC', fzf.lsp_outgoing_calls, { desc = 'Outgoing Calls' })
-- map('n', 'gO', fzf_lua.lsp_document_symbols, { desc = 'Document Symbols' })

-- Код и диагностика
map('n', '<leader>fs', fzf.lsp_document_symbols, { desc = 'Document Symbols' })
map(
  'n',
  '<leader>fS',
  fzf.lsp_workspace_symbols,
  { desc = 'Workspace Symbols' }
)
map(
  'n',
  '<leader>fd',
  fzf.diagnostics_document,
  { desc = 'Document Diagnostics' }
)
map(
  'n',
  '<leader>fD',
  fzf.diagnostics_workspace,
  { desc = 'Workspace Diagnostics' }
)

-- Git
map('n', '<leader>gf', fzf.git_files, { desc = 'Git Files' })
map('n', '<leader>gs', fzf.git_status, { desc = 'Git Status' })
map('n', '<leader>gc', fzf.git_commits, { desc = 'Git Commits' })
map('n', '<leader>gC', fzf.git_bcommits, { desc = 'Buffer Commits' })
map('n', '<leader>gb', fzf.git_branches, { desc = 'Git Branches' })
map('n', '<leader>gB', fzf.git_blame, { desc = 'Git Blame' })
map('n', '<leader>gt', fzf.git_tags, { desc = 'Git Tags' })
map('n', '<leader>gS', fzf.git_stash, { desc = 'Git Stash' })
map('n', '<leader>gd', fzf.git_diff, { desc = 'Git Diff' })
map('n', '<leader>gh', fzf.git_hunks, { desc = 'Git Hunks' })

-- Замена встроенно автодополнения файлов, которое завершается при выборе
-- сегмента пути, что не очень удобно
map('i', '<C-x><C-f>', function()
  fzf.complete_file({
    cmd = 'rg --files',
    winopts = { preview = { hidden = true } },
  })
end, { silent = true, desc = 'Complete File Path' })
