-- ══════════════════════════════════════════════════════════════════════════
--  src/organisms/game_loader.lua — O ÉCRAN DE CARGA DO GAME MODE
--  Da penna do professor BRAGA US.
--
--  O véu de carregamento gamificado: manifesta-se á entrada da GLOBAL AGENDA
--  QUANDO ha trabalho por fazer (cache frio, ou quadros evictados pelo TTL) e
--  exhibe o progresso VERDADEIRO da decodificação (done/total do organismo da
--  agenda), com wordmark Xirod, barra de horizonte, scanlines e percentagem.
--
--  POSTULADOS:
--   * ontop=true, type "menu": mapeia POR CIMA de tudo (o véu da agenda, as
--     barras do game mode) e o picom não lhe applica desfoque.
--   * total=0 = INDETERMINADO (o convert ainda lavra): a barra pulsa vazia e
--     a percentagem cala ("--").
--   * O FAILSAFE de 20s: aconteça o que acontecer (convert morto, PNG podre),
--     o écran JAMAIS prende o operador — esconde-se sózinho.
-- ══════════════════════════════════════════════════════════════════════════

local gears = require("gears")
local wibox = require("wibox")
local dpi   = require("beautiful.xresources").apply_dpi
local p     = require("src.theme.palette")
local ft    = require("src.theme.typography")
local shapes = require("src.tools.shapes")

local BAR_W, BAR_H = dpi(480), dpi(14)

return function(s)
  local geo = s.geometry
  local frac, indeterminate = 0, true

  -- ── AS PEÇAS ──────────────────────────────────────────────────────────────
  local wordmark = wibox.widget {
    text = "GLOBAL AGENDA", font = ft.game_wordmark,
    halign = "center", widget = wibox.widget.textbox,
  }
  local status_tb = wibox.widget {
    text = "A ERGUER O VÉU…", font = ft.game_status,
    halign = "center", widget = wibox.widget.textbox,
  }
  local pct_tb = wibox.widget {
    text = "--", font = ft.game_clock,
    halign = "center", widget = wibox.widget.textbox,
  }

  -- a barra de progresso: trilho chanfrado, enchimento do HORIZONTE até
  -- w*frac, scanlines por cima (a linguagem do mil_panel da agenda)
  local horizon_grad = gears.color {
    type = "linear", from = { 0, 0 }, to = { BAR_W, 0 },
    stops = { { 0, p.data4 }, { 1, p.data3 } },
  }
  local bar = wibox.widget.base.make_widget()
  function bar:fit() return BAR_W, BAR_H end
  function bar:draw(_, cr, w, h)
    -- o trilho
    cr:set_source(gears.color(p.a(p.inset, 0.96)))
    cr:rectangle(0, 0, w, h)
    cr:fill()
    -- o enchimento (indeterminado: faixa curta a varrer? não — quietude
    -- militar: trilho vazio e hazard no remate, o texto é quem fala)
    if not indeterminate and frac > 0 then
      cr:set_source(horizon_grad)
      cr:rectangle(0, 0, w * frac, h)
      cr:fill()
    end
    -- scanlines sobre o todo + orla de 1px
    shapes.scanlines(cr, w, h, { color = p.glow_core, alpha = 0.10, spacing = dpi(3) })
    cr:set_source(gears.color(p.a(p.glow_soft, 0.8)))
    cr:set_line_width(dpi(1))
    cr:rectangle(0.5, 0.5, w - 1, h - 1)
    cr:stroke()
    -- hazard curto no remate direito (o carimbo do mil_panel)
    cr:save()
    cr:translate(w - dpi(30), 0)
    shapes.hazard(cr, dpi(30), h, { color = p.v975, band = dpi(3), gap = dpi(5), alpha = 0.45 })
    cr:restore()
  end

  local loader = wibox {
    screen  = s,
    type    = "menu",
    ontop   = true,
    visible = false,
    x       = geo.x,
    y       = geo.y,
    width   = geo.width,
    height  = geo.height,
    bg      = p.a(p.abyss, 0.97),
  }
  loader:setup {
    nil,
    {
      {
        { wordmark, fg = p.a(p.glow_soft, 0.92), widget = wibox.container.background },
        { status_tb, fg = p.data3, widget = wibox.container.background },
        { bar, halign = "center", widget = wibox.container.place },
        { pct_tb, fg = p.glow_ice, widget = wibox.container.background },
        spacing = dpi(18),
        layout  = wibox.layout.fixed.vertical,
      },
      valign = "center", halign = "center",
      widget = wibox.container.place,
    },
    nil,
    expand = "none",
    layout = wibox.layout.align.vertical,
  }

  local function on_geometry()
    geo = s.geometry
    loader.x, loader.y = geo.x, geo.y
    loader.width, loader.height = geo.width, geo.height
  end
  s:connect_signal("property::geometry", on_geometry)

  -- ── A API ─────────────────────────────────────────────────────────────────
  local failsafe
  local api = {}

  function api:set_progress(done, total, stage)
    if stage and stage ~= "" then status_tb.text = stage end
    if total and total > 0 then
      indeterminate = false
      frac = math.min((done or 0) / total, 1)
      status_tb.text = string.format("%s // %d/%d", stage or status_tb.text, done or 0, total)
      pct_tb.text = string.format("%d%%", math.floor(frac * 100 + 0.5))
    else
      indeterminate = true
      frac = 0
      pct_tb.text = "--"
    end
    bar:emit_signal("widget::redraw_needed")
  end

  function api:show()
    loader.visible = true -- ontop: mapeia por cima de véu e barras
    if failsafe then failsafe:stop() end
    failsafe = gears.timer {
      timeout     = 20,
      single_shot = true,
      autostart   = true,
      callback    = function()
        failsafe = nil
        api:hide() -- o écran JAMAIS prende o operador
      end,
    }
  end

  function api:hide()
    if failsafe then failsafe:stop(); failsafe = nil end
    loader.visible = false
  end

  function api:is_shown()
    return loader.visible
  end

  function api:destroy()
    self:hide()
    s:disconnect_signal("property::geometry", on_geometry)
  end

  return api
end
-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
