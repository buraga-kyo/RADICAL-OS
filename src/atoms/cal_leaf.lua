-- ═══════════════════════════════════════════════════════════════════════════
--  TRACTADO DA FÔLHA DE CALENDÁRIO — src/atoms/cal_leaf.lua
--  Átomo pintado em Cairo · da penna do Doutor Braga Us
-- ═══════════════════════════════════════════════════════════════════════════
--
--  ESTAMPA DA FIGURA, TAL QUAL SE MANIFESTA NO ÉCRAN:
--
--        ╭──────────╮   ← banda de commando: o HORIZONTE do poente
--        │ ▀▀▀ ●● ▀▀│     (magenta -> laranja), com dous furos de argola
--        │          │
--        │    15    │   ← o dia corrente, em tinta clara sobre a treva
--        ╰──────────╯
--
--  RAZÃO DE SER. O emblema do calendário era, na fita rasa, um glypho de
--  catálogo — e o operador julgou-o illegível, como julgara o do teclado. Ora o
--  remédio que ali se applicou (trocar o glypho miúdo por figura pintada em
--  Cairo, por fracções da caixa, e por isso nítida em qualquer medida) applica-
--  se aqui do mesmo modo: uma fôlha de calendário que MOSTRA o dia, em logar de
--  um desenho de calendário que nada informa.
--
--  DOMÍNIO       : táboa `args` — `width`/`height` (pixels já convertidos),
--                  `day` (a cadeia do dia) e `font` (papel typográphico).
--  CONTRA-DOMÍNIO: um widget de medida fixa, munido de `:set_day(cadeia)`.
--  INVARIANTE    : a banda toma sempre 34 centésimos da altura, e os furos
--                  d'ella derivam — donde a figura é fiel a si mesma em
--                  qualquer grandeza, como o pendão nacional. Q.E.D.

local wibox = require("wibox")
local gears = require("gears")
local dpi   = require("beautiful").xresources.apply_dpi
local p     = require("src.theme.palette")
local ft    = require("src.theme.typography")

local function cal_leaf(args)
  args = args or {}
  local width  = args.width  or dpi(24)
  local height = args.height or dpi(26)
  local band_h = math.floor(height * 0.34)   -- a banda de commando, em fracção da caixa

  local day_tb = wibox.widget {
    text   = args.day or "--",
    font   = args.font or ft.value,
    align  = "center",
    valign = "center",
    widget = wibox.widget.textbox,
  }

  -- Pintor da banda e dos furos. O corpo da fôlha vem do `bg`; aqui pinta-se sómente
  -- o que a distingue: a banda em horizonte e as duas argolas, cujo raio e posição
  -- derivam da banda (nunca medidas absolutas). O recorte ao rectângulo arredondado
  -- é obra do contentor, que redirige o desenho a um grupo e o mascara pela fórma.
  local function paint(_, cr, w, h)
    cr:set_source(gears.color {
      type = "linear", from = { 0, 0 }, to = { w, 0 },
      stops = { { 0, p.data4 }, { 1, p.data3 } },
    })
    cr:rectangle(0, 0, w, band_h)
    cr:fill()
    local r = math.max(1, band_h * 0.18)
    local rr, gg, bb = p.rgb(p.v975)
    cr:set_source_rgba(rr, gg, bb, 0.85)
    cr:arc(w * 0.32, band_h * 0.5, r, 0, 2 * math.pi); cr:fill()
    cr:arc(w * 0.68, band_h * 0.5, r, 0, 2 * math.pi); cr:fill()
  end

  local leaf = wibox.widget {
    {
      { day_tb, valign = "center", halign = "center", widget = wibox.container.place },
      top    = band_h,   -- o dia mora ABAIXO da banda, e centra-se no que resta
      widget = wibox.container.margin,
    },
    bg            = p.v975,
    fg            = p.glow_ice,
    shape         = function(cr, w, h) gears.shape.rounded_rect(cr, w, h, dpi(3)) end,
    bgimage       = paint,
    forced_width  = width,
    forced_height = height,
    widget        = wibox.container.background,
  }

  -- Methodo `:set_day` — inscreve o dia corrente. Guardado por nil; sem effeito
  -- collateral algum além do texto (nem relógio, nem leitura de disco).
  function leaf:set_day(d)
    day_tb:set_text(tostring(d or "--"))
  end

  return leaf
end

return cal_leaf
-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
