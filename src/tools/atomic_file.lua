-- Substituição atómica de ficheiros pequenos no mesmo systema de ficheiros.

local M = {}

function M.escrever(caminho, conteudo)
  local temporario = caminho .. ".tmp"
  local ficheiro, erro = io.open(temporario, "w")
  if not ficheiro then return false, erro end

  local escreveu, erro_de_escripta = ficheiro:write(conteudo)
  if escreveu then escreveu, erro_de_escripta = ficheiro:flush() end
  local fechou, erro_de_fecho = ficheiro:close()
  if not escreveu or not fechou then
    os.remove(temporario)
    return false, erro_de_escripta or erro_de_fecho
  end

  local moveu, erro_de_movimento = os.rename(temporario, caminho)
  if not moveu then
    os.remove(temporario)
    return false, erro_de_movimento
  end
  return true
end

return M
