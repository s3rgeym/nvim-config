local create_cmd = vim.api.nvim_create_user_command

-- Plugin management
create_cmd('PackUpdate', function(opts)
  vim.pack.update(#opts.fargs > 0 and opts.fargs or nil)
end, {
  nargs = '*',
  desc = 'Update all plugins',
  complete = function()
    return vim.tbl_map(function(p)
      return p.spec.name
    end, vim.pack.get())
  end,
})

create_cmd('PackClean', function()
  local unused = vim
    .iter(vim.pack.get())
    :filter(function(plugin)
      return not plugin.active
    end)
    :map(function(plugin)
      return plugin.spec.name
    end)
    :totable()

  vim.pack.del(unused)
end, {
  desc = 'Clean unused pluginsn',
})
