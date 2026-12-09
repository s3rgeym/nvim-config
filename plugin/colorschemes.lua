vim.pack.add({
  { src = 'https://github.com/EdenEast/nightfox.nvim' },
  { src = 'https://github.com/Mofiqul/dracula.nvim' },
  -- { src = 'https://github.com/Mofiqul/vscode.nvim' },
  -- В новом неовим появилась встроенная одноименная тема, но в нет комментариев
  -- курсивом
  { src = 'https://github.com/catppuccin/nvim', name = 'catppuccin' },
  { src = 'https://github.com/folke/tokyonight.nvim' },
  { src = 'https://github.com/navarasu/onedark.nvim' },
  { src = 'https://github.com/projekt0n/github-nvim-theme' },
  { src = 'https://github.com/rebelot/kanagawa.nvim' },
  { src = 'https://github.com/rose-pine/neovim', name = 'rose-pine' },
  { src = 'https://github.com/sainnhe/everforest' },
  { src = 'https://github.com/sainnhe/gruvbox-material' },
  -- Какая-то кривая
  -- { src = 'https://github.com/craftzdog/solarized-osaka.nvim' },
  { src = 'https://github.com/marko-cerovac/material.nvim' },
  { src = 'https://github.com/nyoom-engineering/oxocarbon.nvim' },
  -- Сломана
  -- { src = 'https://github.com/olimorris/onedarkpro.nvim' },
})

-- setup для тем как правило вызывать не нужно, если только не требуется настройка
-- require('catppuccin').setup({
--   -- Работает неправильно
--   transparent_background = true,
-- })
