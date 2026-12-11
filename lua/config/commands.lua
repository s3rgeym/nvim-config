local create_cmd = vim.api.nvim_create_user_command

-- Plugin management
create_cmd('PackUpdate', vim.pack.update, { desc = 'Update plugins' })

create_cmd('PackClean', function()
  vim.pack.del(vim
    .iter(vim.pack.get())
    :filter(function(plugin)
      return not plugin.active
    end)
    :map(function(plugin)
      return plugin.spec.name
    end)
    :totable())
end, { desc = 'Clean unused plugins' })
