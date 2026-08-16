-- Molécula presentacional de linhas densas do balcão VALHALLA.

local wibox = require("wibox")
local p = require("src.theme.palette")
local txt = require("src.atoms.txt")


-- § Cada linha compõe duas caixas textuaes e nada sabe do significado dos
-- valores. O organismo fornece a ordem, os pigmentos e o texto já calculado.
local function construir(opcoes)
  opcoes = opcoes or {}
  local lista = wibox.layout.fixed.vertical()
  lista.spacing = opcoes.espaco or (opcoes.escala or 4)
  for _, linha in ipairs(opcoes.linhas or {}) do
    local nome = txt {
      role = linha.papel or "body", text = linha.texto or "",
      color = linha.cor or p.text_primary, upper = linha.versais,
    }
    local detalhe = txt {
      role = "micro", text = linha.detalhe or "",
      color = linha.cor_detalhe or p.text_muted, align = "right",
    }
    lista:add(wibox.widget {
      nome, nil, detalhe,
      expand = "inside",
      layout = wibox.layout.align.horizontal,
    })
  end
  return lista
end

return setmetatable({}, { __call = function(_, opcoes) return construir(opcoes) end })
