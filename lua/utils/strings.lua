local M = {}

function M.is_empty(s)
  return s == nil or s == ''
end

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
