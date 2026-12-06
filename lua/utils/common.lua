local M = {}

function M.join_nonempty(parts, separator)
  return table.concat(
    vim
      .iter(parts)
      :filter(function(part)
        return part ~= ''
      end)
      :totable(),
    separator
  )
end

return M
