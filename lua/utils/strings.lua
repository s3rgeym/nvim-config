local M = {}

function M.is_empty(s)
  return s == nil or s == ''
end

function M.join_nonempty(parts, separator)
  local rv = {}
  for _, part in pairs(parts) do
    if not M.is_empty(part) then
      table.insert(rv, part)
    end
  end
  return table.concat(rv, separator)
end

return M
