-- Molécula presentacional do progresso e da cauda de arranque da VIS.

local wibox = require("wibox")
local p = require("src.theme.palette")
local txt = require("src.atoms.txt")

return function(opcoes)
  opcoes = opcoes or {}
  local escala = opcoes.escala or 4
  local fase = txt { role = "label", text = "AGUARDANDO VIS", color = p.data5 }
  local medida = txt {
    role = "micro", text = "2% · 0s", color = p.text_muted, align = "right",
  }
  local registro = txt {
    role = "micro", text = "O registro surgirá quando o processo nascer.",
    color = p.text_faint, valign = "top", wrap = "word_char",
  }
  local barra = wibox.widget {
    max_value = 100, value = 2, forced_height = escala * 2,
    color = p.data5, background_color = p.inset,
    widget = wibox.widget.progressbar,
  }
  local frente = wibox.widget {
    {
      { fase, medida, expand = "inside", layout = wibox.layout.align.horizontal },
      barra,
      registro,
      spacing = escala * 2,
      layout = wibox.layout.fixed.vertical,
    },
    margins = escala * 2,
    widget = wibox.container.margin,
  }
  local resultado = wibox.widget {
    frente, bg = p.a(p.inset, 0.82), widget = wibox.container.background,
  }

  -- § Recebe somente grandezas já observadas; nenhuma busca ou relógio habita
  -- esta molécula. Valores espúrios são cingidos ao domínio fechado de 0 a 100.
  function resultado:atualizar(dado)
    dado = dado or {}
    local porcento = math.max(0, math.min(100, tonumber(dado.percentual) or 0))
    local alerta = dado.fase == "POSSÍVEL TRAVA"
    local cor = alerta and p.warn or (porcento == 100 and p.ok or p.data5)
    barra.value, barra.color = porcento, cor
    fase:set_span(dado.fase or "AGUARDANDO VIS", cor)
    medida:set_text(string.format("%d%% · %ds", porcento, dado.segundos or 0))
    if dado.texto and dado.texto ~= "" then registro:set_text(dado.texto) end
  end
  return resultado
end
