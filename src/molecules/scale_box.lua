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
--    fit    : mede-se o filho no espaço DILATADO (w/s, h/s) e devolve-se a
--             medida CONTRAHIDA (cw*s, ch*s) — a caixa occupa o que o filho
--             occuparia, multiplicado pela escala. Q.E.D.
--    layout : colloca-se o filho por place_widget_via_matrix(create_scale(s,s)),
--             e a hierarchia encarrega-se do resto (pintura E input).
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
local matrix = require("gears.matrix")

local M = {}

-- Funcção-fábrica: recebe o filho e devolve a caixa escalar.
local function new(child)
  local box = base.make_widget(nil, nil, { enable_properties = true })
  box._child = child
  box._scale = 1

  -- Mede o filho no espaço dilatado; devolve a medida contrahida pela escala.
  function box:fit(ctx, w, h)
    local s = self._scale
    if not self._child then return 0, 0 end
    local cw, ch = base.fit_widget(self, ctx, self._child, w / s, h / s)
    return cw * s, ch * s
  end

  -- Colloca o filho atravez da matriz de escala; input roteado pela hierarchia.
  function box:layout(_, w, h)
    local s = self._scale
    if not self._child then return {} end
    return { base.place_widget_via_matrix(self._child, matrix.create_scale(s, s), w / s, h / s) }
  end

  function box:get_children() return { self._child } end
  function box:set_children(c) self._child = c[1] end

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
