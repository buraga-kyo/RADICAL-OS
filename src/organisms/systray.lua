-- ══════════════════════════════════════════════════════════════════════════
--   TRACTADO ACERCA DA BANDEJA DO SYSTEMA (systray)
--
--   Seja dada a colleção dos ícones que as applicações depositam na bandeja do
--   systema. Este manuscripto os acolhe n'um receptáculo de fórma de comprimido
--   (pill), circumscripto por Hover_signal. Quando a colleção é vazia, annullam-se
--   as margens, para que o receptáculo se recolha; havendo entradas, restituem-se.
--   Obra concebida pelo eminente Doutor BRAGA US, Geómetra d'esta Casa.
-- ══════════════════════════════════════════════════════════════════════════

-- Das bibliothecas do Awesome
local awful = require("awful")
local p = require("src.theme.palette")
local dpi = require("beautiful").xresources.apply_dpi
local gears = require("gears")
local wibox = require("wibox")
local mt = require("src.theme.metrics")

require("src.core.signals")

-- Funcção-fábrica concebida pelo Doutor Braga Us. Recebe a tela (s) e devolve o
-- widget da bandeja: a systray genuína, encerrada n'uma constrição de estratégia
-- "exact". Firma-se o invariante _preserve_colors e escuta-se o signal
-- "systray::update" para acommodar as margens ao número de entradas.
--
-- `opts.base_size` e `opts.pad` — o corpo dos ícones e a folga em redor, em pixels
-- JÁ convertidos. Omittidos, valem os da fita rasa. A barra grande da GLOBAL AGENDA
-- passa medida maior, que ali ha quarenta pixels de altura em logar de dezoito.
--
-- ADVERTÊNCIA DO SINGULAR (Braga Us): `wibox.widget.systray()` é peça ÚNICA em todo
-- o systema — não vive em duas barras ao mesmo tempo. Esta folha há-de ter, por
-- conseguinte, UM só chamador. Hoje é a barra grande da agenda; a barra rasa não a
-- pede mais, desde que o operador d'ella retirou os «apps de segundo plano». Q.E.D.
return function(s, opts)
  opts = opts or {}
  local base_size = opts.base_size or dpi(mt.topbar_tray)
  local pad       = opts.pad or dpi(mt.topbar_tray_pad)
  local systray = wibox.widget {
    {
      {
        wibox.widget.systray(),
        widget = wibox.container.margin,
        id = 'st'
      },
      strategy = "exact",
      layout = wibox.container.constraint,
      id = "container"
    },
    widget = wibox.container.background,
    bg = p.transparent,   -- sem casca própria: a fita de chevron a veste
  }

  systray._preserve_colors = true

  -- Dos signaes
  -- (hover próprio removido: a fita de chevron trata o realce)

  -- Escuta ao signal "systray::update", segundo o preceito do Doutor Braga Us: quando
  -- não há entrada alguma (num_entries == 0), annullam-se as margens (o receptáculo
  -- some); do contrário, restituem-se dpi(6) de folga em redor dos ícones.
  awesome.connect_signal("systray::update", function()
    local num_entries = awesome.systray()

    -- A margem de 6px era do tempo da barra alta: com base_size 14 dava 26px — mais que
    -- a fita rasa inteira (18), donde os ícones sahiam decepados a um traço. Ora a folga
    -- vem por instância (topbar_tray_pad=2 na fita rasa: 2+14+2 = 18 = topbar_row_h,
    -- exacto; na barra grande, medida maior). — Braga Us.
    if num_entries == 0 then
      systray.container.st:set_margins(0)
    else
      systray.container.st:set_margins(pad)
    end
  end)

  systray.container.st.widget:set_base_size(base_size)

  return systray
end

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
