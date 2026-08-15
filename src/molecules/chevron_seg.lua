-- ══════════════════════════════════════════════════════════════════════════════════════
--  TRACTADO DO SEGMENTO-CHEVRON GENÉRICO — src/molecules/chevron_seg.lua
--
--  Casca powerline REUTILIZÁVEL (a mesma arte das tags/tasklist): uma seta de dous tons —
--  orla (edge) por baixo, enchimento (fill) recuado 1.5px por cima — que ENVOLVE um conteúdo
--  qualquer (texto/ícone/systray). Ao contrário de tag_tab/app_lozenge (presos a tag/cliente),
--  este aceita `content` arbitrário, direção (`point_left`) e posição na fita (`terminus`), de
--  sorte que a fita da DIREITA da barra superior se erga espelhada (apontando à esquerda) com
--  o mesmo chevron roxo do resto. — na tradição do Doutor Braga Us.
--
--    local chevron_seg = require("src.molecules.chevron_seg")
--    local seg = chevron_seg { content = w, terminus = true, on_click = fn }
--    seg:set_active(true)   -- acende (fill claro + orla glow_ice), p.ex. dashboard aberto
-- ══════════════════════════════════════════════════════════════════════════════════════

local awful  = require("awful")
local gears  = require("gears")
local wibox  = require("wibox")
local dpi    = require("beautiful").xresources.apply_dpi
local p      = require("src.theme.palette")
local mt     = require("src.theme.metrics")
local shapes = require("src.tools.shapes")
local base   = require("wibox.widget.base")

-- ── O CENTRADOR VERTICAL PRÓPRIO (LEMMA DA JANELA DA MORTE — Braga Us) ──────
-- O align.vertical de expand="none" PERDE o widget do meio quando o fit d'este
-- cai no vão (h-2, h) exclusivo: upstream align.lua:147 faz
-- size_remains = floor((h - size_second)/2) e o guard `size_remains > 0` da
-- colocação final descarta o meio por inteiro — o segmento mede a largura
-- certa e não estampa glypho algum. O vão depende das alturas FRACIONÁRIAS do
-- dpi, d'onde a praga parece não-determinística (fonte 16 escapa, fonte 20 cai;
-- provado por bisecção e find_widgets no Xephyr). Este contentor centra por
-- arithmética própria, sem vão: fit = fit do filho; layout = filho a
-- y = floor((h-ch)/2), altura min(ch, h). Q.E.D.
local function vcenter(child)
  local w = base.make_widget(nil, nil, { enable_properties = true })
  w._child = base.make_widget_from_value(child) -- admitte widget OU taboa declarativa
  function w:fit(ctx, aw, ah)
    local cw, ch = base.fit_widget(self, ctx, self._child, aw, ah)
    return cw, ch
  end
  function w:layout(ctx, aw, ah)
    local _, ch = base.fit_widget(self, ctx, self._child, aw, ah)
    return { base.place_widget_at(self._child, 0, math.floor((ah - ch) / 2), aw, math.min(ch, ah)) }
  end
  function w:get_children() return { self._child } end
  function w:set_children(c) self._child = c[1] end
  return w
end

-- Gradiente vertical (180º) na altura `h` — auxiliar de Braga Us.
local function vgrad(h, stops)
  return gears.color { type = "linear", from = { 0, 0 }, to = { 0, h }, stops = stops }
end

-- Funcção CARDEAL. Domínio: táboa `args`. Contra-domínio: um widget-segmento powerline
-- munido de :set_active. Os invólucros guardam-se em referências directas (R1); hover e
-- toque atam-se UMA só vez (R7).
local function chevron_seg(args)
  args = args or {}
  local height     = args.height or dpi(mt.topbar_row_h)
  local point_left = args.point_left ~= false        -- por defeito aponta à ESQUERDA (fita da direita)
  local terminus   = args.terminus and true or false
  local do_hover   = args.hover ~= false
  -- args.tip (px crus, dpi aqui): ponta por instância — a barra grande do game
  -- mode veste segmentos altos com ponta proporcional sem tocar o token global.
  local tip        = args.tip and dpi(args.tip) or dpi(mt.powerline_tip)
  -- THEÓREMA DA GUARNIÇÃO MÍNIMA (vide metrics.lua): pad >= T + G, com G = 8 de folga
  -- visível. Simétrico, de sorte que o conteúdo se centre entre as duas diagonaes.
  local pad_l      = args.pad_l or (tip + dpi(8))
  local pad_r      = args.pad_r or (tip + dpi(8))

  -- paletas (kit .tag): repouso vs aceso (== tag seleccionada). AMBOS os estados admittem
  -- ora substituição — `args.fill_on`/`args.edge_on` para o ACESO, `args.edge_off` para a
  -- orla de REPOUSO —, de sorte que um consumidor vista o segmento com outra libré sem se
  -- forjar molécula nova. V.g. os lozangos de telemetria: ao alerta tomam o HORIZONTE da
  -- aba eleita por enchimento, e em repouso o MESMO horizonte por orla. — Braga Us.
  -- Sub-funcção: admitte tanto uma côr (cadeia) quanto um descriptor { stops = … }, que se
  -- verte em gradiente vertical na altura verdadeira do segmento.
  local function libre(v, fallback)
    if v == nil then return fallback end
    if type(v) == "table" and v.stops then return vgrad(height, v.stops) end
    return v
  end
  local EDGE_REST = libre(args.edge_off, p.glow_soft)
  local EDGE_ON   = libre(args.edge_on, p.glow_ice)
  local FILL_REST = vgrad(height, { { 0, p.v700 }, { 0.6, p.v800 }, { 1, p.v900 } })
  -- Aceso rebaixado UM degrau: o conteúdo v50/glow_ice ganha contraste sobre o violeta.
  local FILL_ON   = libre(args.fill_on,
    vgrad(height, { { 0, p.v500 }, { 0.6, p.v700 }, { 1, p.v800 } }))

  -- fórma — TRÊS variantes da aresta OPPOSTA á ponta (vide shapes.powerline):
  --   flat=true      -> aresta PLANA (a «bunda plana»): o segmento que ABRE a fita e cuja
  --                     ponta entra no vizinho, tal e qual as abas das áreas de trabalho;
  --   terminus=true  -> vértice CONVEXO (ponta dupla): o que FECHA a fita;
  --   nenhum dos dous-> entalhe côncavo (socket), que RECEBE a ponta do anterior.
  -- Espelhada em x se point_left.
  local arrow = args.flat
    and shapes.powerline { point_left = point_left, flat_left = true, tip = tip }
    or (terminus
      and shapes.powerline { point_left = point_left, flat_left = false, tip = tip }
      or  shapes.powerline { point_left = point_left, socket = true, tip = tip })

  -- Na variante PLANA, o flanco chato não tem diagonal alguma a evitar: a guarnição desse
  -- lado dispensa a folga de T (do contrário o conteúdo ficaria visivelmente descentrado).
  if args.flat and not (args.pad_l and args.pad_r) then
    if point_left then pad_r = args.pad_r or dpi(8) else pad_l = args.pad_l or dpi(8) end
  end

  local content_wrap = wibox.widget {
    -- Centragem vertical pelo CENTRADOR PRÓPRIO (vide o LEMMA DA JANELA DA
    -- MORTE, supra) — nem align expand="none" (perde o meio no vão (h-2,h)),
    -- nem container.place (infiel, vide a memória do repositório).
    vcenter(args.content),
    left = pad_l, right = pad_r, widget = wibox.container.margin,
  }

  local inner = wibox.widget {
    content_wrap, bg = FILL_REST, shape = arrow, widget = wibox.container.background,
  }
  local outer = wibox.widget {
    { inner, margins = dpi(1.5), widget = wibox.container.margin },
    bg            = EDGE_REST,
    shape         = arrow,
    forced_height = height,
    widget        = wibox.container.background,
  }
  outer._preserve_colors = true

  -- ---- estado (aceso) + hover -------------------------------------------------
  outer._active, outer._hovered = false, false
  function outer:apply_state()
    if self._active then
      inner.bg, self.bg = FILL_ON, EDGE_ON
    elseif self._hovered then
      inner.bg, self.bg = FILL_REST, EDGE_ON
    else
      inner.bg, self.bg = FILL_REST, EDGE_REST
    end
  end
  function outer:set_active(on)
    self._active = on and true or false
    self:apply_state()
  end

  if do_hover then
    outer:connect_signal("mouse::enter", function()
      outer._hovered = true; outer:apply_state()
      local wb = mouse.current_wibox; if wb then wb.cursor = "hand1" end
    end)
    outer:connect_signal("mouse::leave", function()
      outer._hovered = false; outer:apply_state()
      local wb = mouse.current_wibox; if wb then wb.cursor = "left_ptr" end
    end)
  end

  if args.on_click then
    outer:buttons(gears.table.join(awful.button({}, 1, function() args.on_click() end)))
  end

  return outer
end

-- Exporta-se como taboa invocável: chevron_seg{...} segue valendo, e o
-- centrador vertical (immune á janela da morte) fica ao dispor dos organismos
-- (chevron_seg.vcenter). — Braga Us.
return setmetatable({ vcenter = vcenter }, { __call = function(_, args) return chevron_seg(args) end })

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
