-- Átomo pictórico: uma única superfície Cairo com moldura pixel VALHALLA.

local gears = require("gears")
local wibox = require("wibox")
local p = require("src.theme.palette")


-- § A superfície recebe somente escala e pigmento; conteúdo algum habita o
-- átomo. Moléculas posteriores a empilharão sob texto e controles.
local function construir(opcoes)
  opcoes = opcoes or {}
  local escala = opcoes.escala or 4
  local realce = opcoes.realce or p.v700
  local superficie = wibox.widget.base.make_widget()

  function superficie:draw(_, cr, largura, altura)
    cr:set_source(gears.color(p.a(p.panel, p.alpha.panel)))
    cr:rectangle(0, 0, largura, altura)
    cr:fill()
    local aneis = {
      { escala, p.abyss },
      { escala * 2, realce },
      { escala * 3, p.a(p.glow_core, p.alpha.graph_halo) },
      { escala * 4, p.a(p.glow_core, p.alpha.chip_bg) },
    }
    for _, anel in ipairs(aneis) do
      cr:set_line_width(escala)
      cr:set_source(gears.color(anel[2]))
      local recuo = anel[1] - escala / 2
      cr:rectangle(recuo, recuo, largura - 2 * recuo, altura - 2 * recuo)
      cr:stroke()
    end
  end

  return superficie
end

return setmetatable({}, { __call = function(_, opcoes) return construir(opcoes) end })
