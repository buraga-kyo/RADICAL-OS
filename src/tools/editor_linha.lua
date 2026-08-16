-- Editor puro de uma linha para o caçador de teclas da VIS.

local M = {}

local function apagar_ultimo(texto)
  local inicio = utf8.offset(texto, -1)
  return inicio and texto:sub(1, inicio - 1) or ""
end

function M.aplicar(texto, tecla)
  texto = texto or ""
  if tecla == "Escape" then return texto, "cancelar" end
  if tecla == "Return" or tecla == "KP_Enter" then
    return texto, texto:match("%S") and "enviar" or "nada"
  end
  if tecla == "BackSpace" then return apagar_ultimo(texto), "mudar" end
  if tecla == "space" then return texto .. " ", "mudar" end
  if utf8.len(tecla) == 1 and tecla:byte() >= 32 then
    return texto .. tecla, "mudar"
  end
  return texto, "nada"
end

return M
