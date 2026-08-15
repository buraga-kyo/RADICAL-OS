local lfs = require("lfs")
local ficheiro_atomico = require("src.tools.atomic_file")

local M = {}

function M.assinatura(caminho, passo)
  local atributos = lfs.attributes(caminho)
  if not atributos then return nil end
  return table.concat({ atributos.size, atributos.modification, passo }, ":")
end

function M.validar(directorio, assinatura)
  if not assinatura then return nil end
  local manifesto = io.open(directorio .. ".manifest", "r")
  if not manifesto then return nil end
  local sello, total = manifesto:read("*l"), tonumber(manifesto:read("*l"))
  manifesto:close()
  if sello ~= assinatura or not total or total < 1 then return nil end
  local presentes = 0
  local passou, iterador, estado = pcall(lfs.dir, directorio)
  if not passou then return nil end
  for nome in iterador, estado do
    if nome:match("^frame_%d+%.png$") then presentes = presentes + 1 end
  end
  return presentes == total and total or nil
end

function M.marcar(directorio, assinatura, total)
  if not assinatura or not total or total < 1 then return false end
  return ficheiro_atomico.escrever(
    directorio .. ".manifest", assinatura .. "\n" .. total .. "\n")
end

return M
