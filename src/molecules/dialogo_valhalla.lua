-- Molécula presentacional do diálogo: histórico, estado e linha de entrada.

local wibox = require("wibox")
local p = require("src.theme.palette")
local txt = require("src.atoms.txt")

return function(opcoes)
  opcoes = opcoes or {}
  local escala = opcoes.escala or 4
  local historico = txt {
    role = "body", text = opcoes.historico or "VIS pronta.",
    color = p.text_primary, valign = "top", ellipsize = "end", wrap = "word_char",
  }
  historico.forced_height = escala * 48
  local estado = txt {
    role = "micro", text = opcoes.estado or "LOCAL · OCIOSA",
    color = p.text_muted, align = "right",
  }
  estado.forced_height = escala * 5
  local entrada = txt {
    role = "body", text = "▸ ", color = p.v975,
    valign = "center", ellipsize = "start",
  }
  entrada.forced_height = escala * 8
  local corpo = wibox.widget {
    historico, estado, entrada,
    spacing = escala,
    layout = wibox.layout.fixed.vertical,
  }

  function corpo:definir_historico(valor) historico:set_text(valor) end
  function corpo:definir_estado(valor) estado:set_text(valor) end
  function corpo:definir_entrada(valor)
    entrada:set_text("▸ " .. (valor or "") .. "_" )
  end
  return corpo
end
