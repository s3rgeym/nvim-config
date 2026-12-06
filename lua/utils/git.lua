local M = {}

--- Асинхронно получает git-ветку для директории файла текущего буфера.
--- @param callback fun(branch: string|nil) nil, если не репозиторий или detached HEAD
--- @param cwd? string по умолчанию — директория текущего буфера
function M.get_branch(callback, cwd)
  cwd = cwd or vim.fn.expand('%:p:h')

  vim.system(
    { 'git', 'branch', '--show-current' },
    { text = true, cwd = cwd },
    function(res)
      local branch = vim.trim(res.stdout)
      vim.schedule(function()
        callback(branch ~= '' and branch or nil)
      end)
    end
  )
end

return M
