-- Revelador textual cancelável; cadência fóra do laço de desenho.

local gears = require("gears")

return function(opcoes)
  opcoes = opcoes or {}
  local api = {}
  local relogio

  function api:parar()
    if relogio then relogio:stop(); relogio = nil end
  end

  function api:mostrar(texto, actualizar, concluir)
    self:parar()
    local letras = {}
    for _, codigo in utf8.codes(texto or "") do
      letras[#letras + 1] = utf8.char(codigo)
    end
    local indice, passo = 0, opcoes.passo or 3
    relogio = gears.timer {
      timeout = opcoes.intervalo or 0.018,
      autostart = true,
      callback = function()
        indice = math.min(#letras, indice + passo)
        actualizar(table.concat(letras, "", 1, indice))
        if indice >= #letras then
          api:parar()
          if concluir then concluir() end
        end
      end,
    }
  end

  return api
end
