-- Для диагностики используй `:checkhealth vim.lsp`
-- `:lsp restart` — для перезагрузки
local capabilities = vim.lsp.protocol.make_client_capabilities()

--------------------------------------------------------------------------------
-- Отслеживание изменений файлов
--------------------------------------------------------------------------------

-- Эти capabilities поддерживаются не всеми языковыми серверами

-- Языковой сервер регистрирут паттерны типа **/*.ts, а редактор
-- отслеживает изменения внешние файлов, уведомляя об этом сервер.
-- Когда полезно? - При выполнении git checkout/git pull, mv же не будет
-- работать потому как это две операции удаление и создание нового файла
-- По умолчанию эта настройка отключена из-за большой нагрузки
-- Судя по исходникам, требует установки inotify-tools?
-- Смотри вывод :checkhealth vim.lsp
-- Должно быть что-то: Filewatch backend: inotify
-- :lua =require('vim._watch').active()
capabilities.workspace.didChangeWatchedFiles.dynamicRegistration = true

-- Аналогичный механизм, но тут редактор через плагины изменяет файлы и
-- уведомляет об этом
-- сервер... Переименование импортов работает через него.
capabilities.workspace.fileOperations = {
  dynamicRegistration = true,
  -- didCreate = true,
  -- willCreate = true,
  didRename = true,
  willRename = true,
  -- didDelete = true,
  -- willDelete = true,
}

-- Настройки для всех серверов
-- Эти настройки применяются при подключении к LSP-серверу
vim.lsp.config('*', { capabilities = capabilities })

-- Многие отключают подсветку semantic tokens, т.к. за подсветку отвечает
-- treesitter, но я так и не понял, чем она мешает
-- https://gist.github.com/swarn/fb37d9eefe1bc616c2a7e476c0bc0316
-- vim.lsp.semantic_tokens.enable(false)

-- Уровень логирования
-- Сообщения можно посмотреть через :log lsp
-- Можно временно повысить уровень логирования :lua vim.lsp.log.set_level('debug')
vim.lsp.log.set_level('WARN')

-- ========================= LSP-серверы =========================
-- Сами настройки задаются плагином nvim-lspconfig и переопределяются в
-- <rtp>/after/lsp

vim.lsp.enable({
  -- sudo pacman -S lua-language-server stylua
  'lua_ls',
  'stylua',

  -- sudo pacman -S vim-language-server
  'vimls',

  -- sudo pacman -S vscode-html-languageserver
  'html',

  -- sudo pacman -S vscode-json-languageserver
  'jsonls',

  -- sudo pacman -S vscode-css-languageserver
  'cssls',

  -- sudo pacman -S yaml-language-server
  'yamlls',

  -- sudo pacman -S typescript-language-server
  'ts_ls',

  -- sudo pacman -S vue-language-server
  'vue_ls',

  -- sudo pacman -S bash-language-server
  'bashls',

  -- sudo pacman -S dockerfile-language-server
  'dockerls',

  -- sudo pacman -S biome
  -- 'biome',

  -- sudo pacman -S tombi
  'tombi',

  -- Быстрый, но не умеет править импорты после переименования файла
  -- sudo pacman -S ty
  -- 'ty',

  -- sudo pacman -S basedpyright
  'basedpyright',

  -- sudo pacman -S ruff
  -- Добавляет code actions
  'ruff',

  -- sudo pacman -S gopls
  'gopls',

  -- sudo pacman -S rust-analyzer
  'rust_analyzer',

  -- sudo pacman -S composer
  -- composer global require -W phpactor/phpactor
  'phpactor',
})

-- Это сочетание всегда работает с текущим буфером
vim.keymap.set('n', '<leader>oi', function()
  vim.lsp.buf.code_action({
    context = { only = { 'source.organizeImports' }, diagnostics = {} },
    apply = true,
  })
end, { desc = 'Organize imports' })

local function pumvisible()
  return tonumber(vim.fn.pumvisible()) == 1
end

local lsp_group = vim.api.nvim_create_augroup('LspConfig', { clear = true })

local highlight_group =
  vim.api.nvim_create_augroup('LspHighlight', { clear = false })

-- https://mintlify.wiki/neovim/neovim/lsp/completion
vim.api.nvim_create_autocmd('LspAttach', {
  group = lsp_group,
  callback = function(args)
    local client = assert(vim.lsp.get_client_by_id(args.data.client_id))
    local bufnr = args.buf

    -- gqq не будет без этого работать, так как по умолчанию на это сочетание
    -- вешается форматирование через lsp
    vim.bo[bufnr].formatexpr = nil

    local function bufmap(lhs, rhs, opts, modes)
      local options = vim.tbl_extend('force', {
        silent = true,
        buffer = bufnr,
      }, type(opts) == 'string' and { desc = opts } or opts or {})
      vim.keymap.set(modes or 'n', lhs, rhs, options)
    end

    -- Сочетания доступны во всех буферах с подключенным LSP
    -- Об <C-x><C-o> пальцы сломаешь
    bufmap('<C-Space>', vim.lsp.completion.get, 'Trigger Completion', 'i')

    -- Сочетания для перехода по коду
    bufmap('gd', vim.lsp.buf.definition, 'Go to Definition')
    bufmap('gD', vim.lsp.buf.declaration, 'Go to Declaration')

    -- Показать сигнатуру функции
    -- На <C-s> уже висит + это сочетание используется для ввода диграфов
    -- <C-k>12 вставит ½, см. список :digraphs
    -- bufmap('<C-k>', vim.lsp.buf.signature_help, 'Signature Help', 'i')

    -- Подтверждение выбора по Enter, так как неудобно тянуться до <C-y>
    bufmap('<cr>', function()
      return pumvisible() and '<C-y>' or '<cr>'
    end, { expr = true }, 'i')

    bufmap('<Esc>', function()
      return pumvisible() and '<C-e>' or '<Esc>'
    end, { expr = true }, 'i')

    -- <C-n> не назначаем, так как он и так вызывает дополнение keyword,
    -- если меню автодополнения не открыто

    -- Выбор вариантов по Tab и Shift-Tab, а если меню закрыто, то прыжок по сниппету
    bufmap('<Tab>', function()
      if pumvisible() then
        return '<C-n>'
      elseif vim.snippet.active({ direction = 1 }) then
        return '<Cmd>lua vim.snippet.jump(1)<CR>'
      end
      return '<Tab>'
    end, { expr = true }, 'i')

    bufmap('<S-Tab>', function()
      if pumvisible() then
        return '<C-p>'
      elseif vim.snippet.active({ direction = -1 }) then
        return '<Cmd>lua vim.snippet.jump(-1)<CR>'
      end
      return '<S-Tab>'
    end, { expr = true }, 'i')

    -- По умолчанию автодополнение вызывается при вводе ".", но это не очень
    -- удобно. Показываем варианты при вводе букв, цифр, "." и "_".
    if client:supports_method('textDocument/completion', bufnr) then
      local chars = { '.', '_' }

      for i = 0, 61 do
        local base = i < 10 and 48 or i < 36 and 55 or 61
        table.insert(chars, string.char(base + i))
      end

      client.server_capabilities.completionProvider.triggerCharacters = chars

      vim.lsp.completion.enable(true, client.id, bufnr, { autotrigger = true })
    end

    -- Inlay Hints
    if client:supports_method('textDocument/inlayHint', bufnr) then
      vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
      bufmap('<leader>th', function()
        vim.lsp.inlay_hint.enable(
          not vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr }),
          { bufnr = bufnr }
        )
      end, 'Toggle Inlay Hints')
    end

    -- CodeLens
    -- Поддерживается gopls (запускается через grx)
    -- if client:supports_method('textDocument/codeLens', bufnr) then
    --   vim.lsp.codelens.enable(true, { bufnr = bufnr })
    -- end

    -- Linked Editing
    -- Автоматическое переименование закрывающего тега
    if client:supports_method('textDocument/linkedEditingRange', bufnr) then
      vim.lsp.linked_editing_range.enable(true, {
        client_id = client.id,
      })
    end

    -- Отображение hex-цветов включено по умолчанию с 0.12
    -- Подсветка упоминаний символа под курсором
    if client:supports_method('textDocument/documentHighlight', bufnr) then
      vim.api.nvim_clear_autocmds({
        group = highlight_group,
        buffer = bufnr,
      })

      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
        group = highlight_group,
        buffer = bufnr,
        callback = vim.lsp.buf.document_highlight,
      })

      vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
        group = highlight_group,
        buffer = bufnr,
        callback = vim.lsp.buf.clear_references,
      })
    end
  end,
})
