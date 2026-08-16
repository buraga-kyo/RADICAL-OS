-- Molécula presentacional: moldura pixel, cabeçalho e corpo substituível.

local wibox = require("wibox")
local p = require("src.theme.palette")
local txt = require("src.atoms.txt")
local superficie_pixel = require("src.atoms.superficie_pixel")


-- § Compõe átomos sem conhecer ledger, relógio ou acção. Todo dado entra nas
-- opções e todo gesto futuro há-de sahir por retorno de chamada do organismo.
local function construir(opcoes)
  opcoes = opcoes or {}
  local escala = opcoes.escala or 4
  local titulo = txt {
    role = "label", text = opcoes.titulo or "", upper = true,
    color = p.v975, valign = "center",
  }
  local direito = txt {
    role = "micro", text = opcoes.direito or "", upper = true,
    color = p.v975, align = "right", valign = "center",
  }
  local cabecalho = wibox.widget {
    {
      titulo, nil, direito,
      expand = "inside",
      layout = wibox.layout.align.horizontal,
    },
    left = escala * 2, right = escala * 2,
    widget = wibox.container.margin,
  }
  cabecalho = wibox.widget {
    cabecalho, forced_height = escala * 7,
    bg = p.data4, widget = wibox.container.background,
  }
  local conteudo = wibox.widget {
    opcoes.corpo or wibox.widget.base.make_widget(),
    margins = escala * 3,
    widget = wibox.container.margin,
  }
  local frente = wibox.widget {
    cabecalho, conteudo,
    layout = wibox.layout.fixed.vertical,
  }
  local resultado = wibox.widget {
    superficie_pixel { escala = escala, realce = opcoes.realce },
    frente,
    layout = wibox.layout.stack,
  }
  resultado._painel_direito = direito
  resultado._painel_corpo = opcoes.corpo
  return resultado
end

return setmetatable({}, { __call = function(_, opcoes) return construir(opcoes) end })
