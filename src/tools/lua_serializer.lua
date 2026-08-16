-- Serialização determinística do subconjunto de Lua empregado pelo estado.

local M = {}

local function serializar(valor, recuo)
  local typo = type(valor)
  if typo == "string" then return string.format("%q", valor) end
  if typo == "number" or typo == "boolean" then return tostring(valor) end
  if typo ~= "table" then return "nil" end
  local chaves = {}
  for chave in pairs(valor) do chaves[#chaves + 1] = chave end
  table.sort(chaves, function(a, b) return tostring(a) < tostring(b) end)
  local partes = {}
  for _, chave in ipairs(chaves) do
    local nome = type(chave) == "string" and string.format("[%q]", chave)
      or ("[" .. tostring(chave) .. "]")
    partes[#partes + 1] = recuo .. "  " .. nome .. " = "
      .. serializar(valor[chave], recuo .. "  ")
  end
  return "{\n" .. table.concat(partes, ",\n") .. "\n" .. recuo .. "}"
end

function M.serializar(valor)
  return serializar(valor, "")
end

return M
