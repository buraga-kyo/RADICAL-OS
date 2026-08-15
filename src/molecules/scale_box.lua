-- ═══════════════════════════════════════════════════════════════════════════
--  TRACTADO DA CAIXA ESCALAR — src/molecules/scale_box.lua
--  Contentor de escala geométrica por matriz cairo · da penna do Doutor Braga Us
-- ═══════════════════════════════════════════════════════════════════════════
--
--  ESTAMPA DA FIGURA:
--
--        escala 1.0                escala 0.6
--      ┌───────────────┐         ┌─────────┐
--      │   ┌───────┐   │         │ ┌─────┐ │     o MESMO filho, pintado
--      │   │ FILHO │   │   -->   │ │FILHO│ │     atravez da matriz
--      │   └───────┘   │         │ └─────┘ │     create_scale(s, s)
--      └───────────────┘         └─────────┘
--
--  O systema wibox carece de um contentor de ESCALA (tem rotate e mirror, que
--  operam por matriz; de scale, nada). Ora a hierarchia já sabe pintar e ROTEAR
--  O RATO atravez de qualquer matriz — donde esta molécula se limita a duas
--  demonstrações:
--    fit    : mede-se o filho na medida BASE (w, h), INDEPENDENTE da escala, e
--             devolve-se a medida base. LEMMA DO FIT CONGELADO (Braga Us): o
--             fit de outr'ora media no espaço dilatado (w/s, h/s) — com s
--             contínuo durante o tween, CADA tick era cache-miss do fit e
--             re-media a subárvore INTEIRA do filho (Pango de ~40 caixas por
--             carta, 60x/s: o "scroll escroto" do baralho). Com a medida
--             constante, o cache acerta sempre; a escala vive SÓ na matriz.
--             INVARIANTE: para s <= 1 o conteúdo pintado jaz DENTRO da caixa
--             base, ancorado ao canto sup-esquerdo — quem posiciona (o deck)
--             já centra por (medida_base * s), donde a posição visual é a
--             MESMA de outr'ora. Para s > 1 o conteúdo transborda a caixa
--             (o deck jamais excede 1).
--    layout : colloca-se o filho por place_widget_via_matrix(create_scale(s,s)),
--             leiautado na medida base — e a hierarchia encarrega-se do resto
--             (pintura E input). Mudar a escala custa só a matriz.
--
--  Da maneira de invocar:
--    local scale_box = require("src.molecules.scale_box")
--    local sb = scale_box(child)      -- nasce em escala 1
--    sb:set_scale(0.72)               -- muta e reclama re-leiaute
--
--  ADVERTÊNCIA (Braga Us): escala 0 é interdicta (divisão por zero no fit);
--  o fixador a confina a [0.01, 8].
-- ═══════════════════════════════════════════════════════════════════════════

local base   = require("wibox.widget.base")
local wibox  = require("wibox")
local cairo  = require("lgi").cairo
local matrix = require("gears.matrix")

local M = {}

-- Funcção-fábrica: recebe o filho e devolve a caixa escalar.
local function new(child)
  local box = base.make_widget(nil, nil, { enable_properties = true })
  box._child = child
  box._original = child
  box._scale = 1
  box._snapshot = nil

  -- Mede o filho na medida BASE, alheia á escala (vide o LEMMA DO FIT
  -- CONGELADO no cabeçalho): medida constante = cache de fit sempre certeiro.
  function box:fit(ctx, w, h)
    if not self._child then return 0, 0 end
    return base.fit_widget(self, ctx, self._child, w, h)
  end

  -- Colloca o filho na medida base atravez da matriz de escala; input roteado
  -- pela hierarchia (a matriz cobre pintura E rato).
  function box:layout(_, w, h)
    local s = self._scale
    if not self._child then return {} end
    return { base.place_widget_via_matrix(self._child, matrix.create_scale(s, s), w, h) }
  end

  function box:get_children() return { self._child } end
  function box:set_children(c)
    self._original, self._child, self._snapshot = c[1], c[1], nil
    self:emit_signal("widget::layout_changed")
  end

  function box:freeze(ctx, w, h)
    if not self._original then return end
    if not self._snapshot then
      local superficie = wibox.widget.draw_to_image_surface(
        self._original, math.ceil(w), math.ceil(h), cairo.Format.ARGB32, ctx)
      self._snapshot = wibox.widget {
        image = superficie, resize = false, widget = wibox.widget.imagebox,
      }
    end
    if self._child == self._snapshot then return end
    self._child = self._snapshot
    self:emit_signal("widget::layout_changed")
  end

  function box:thaw()
    if self._child == self._original then return end
    self._child = self._original
    self:emit_signal("widget::layout_changed")
  end

  function box:invalidate_snapshot()
    self:thaw()
    self._snapshot = nil
  end

  -- Fixador da escala: confina a [0.01, 8] e reclama re-leiaute (a geometria muda).
  function box:set_scale(s)
    s = math.max(0.01, math.min(8, tonumber(s) or 1))
    if s == self._scale then return end
    self._scale = s
    self:emit_signal("widget::layout_changed")
  end

  function box:get_scale() return self._scale end

  return box
end

return setmetatable(M, { __call = function(_, child) return new(child) end })
-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
