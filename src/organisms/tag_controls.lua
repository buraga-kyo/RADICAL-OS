-- ══════════════════════════════════════════════════════════════════════════
--   TRACTADO ACERCA DO CLUSTER DE GOVERNO DAS TAGS (VIOLET HUD · kit .tagctl)
--
--   Considere-se, ao fim da barra das tags, uma pequena CONCHA de fórma
--   "military-tech": um rectângulo chanfrado à dextra (cantos tr+br decepados a
--   7px) cuja aresta é de line_base (1px), o enchimento um gradiente panel_hi→
--   panel, ornado de malha hexagonal ténue, de um filete de brilho no topo e de
--   uma faixa de perigo (hazard). Dentro d'ella alojam-se quatro botões, cada
--   qual chanfrado (tl+br a 3px), de gradiente vertical e íco NÉON alaranjado.
--   A aresta ESQUERDA é plana e recúa 22px sob a última aba (composição no
--   topbar), que a recobre — mesmo comportamento powerline das abas.
--   As quatro acções, invariantes, são:
--     ADD   (+) : cria uma tag "NEW" nesta tela e a elege.
--     DEL   (−) : suprime a tag eleita, conservando ao menos uma.
--     LEFT  (‹) : translada a tag corrente uma posição à esquerda.
--     RIGHT (›) : translada a tag corrente uma posição à direita.
--   Systema disposto pelo eminente Doutor BRAGA US, Geómetra d'esta Casa.
-- ══════════════════════════════════════════════════════════════════════════

local awful  = require("awful")
local wibox  = require("wibox")
local gears  = require("gears")
local dpi    = require("beautiful.xresources").apply_dpi
local p      = require("src.theme.palette")
local mt     = require("src.theme.metrics")
local shapes = require("src.tools.shapes")
local icon   = require("src.atoms.icon")

-- Fórma dos botões (kit .tagctl__b clip-path): chanfro de 3px em tl + br.
local BTN_CHAMFER = shapes.chamfer(dpi(mt.tagctl_btn_chamfer), { tl = true, tr = false, br = true, bl = false })
-- Fórma da concha (kit .tagctl clip-path): chanfro de 7px em tr + br; esquerda plana.
local SHELL = shapes.chamfer(dpi(mt.chamfer), { tl = false, tr = true, br = true, bl = false })

-- ── DAS MEDIDAS DERIVADAS (Braga Us) ────────────────────────────────────────
-- INNER_H é a altura ÚTIL da concha: a fita rasa menos as duas arestas de 1px. BTN é o
-- lado do botão, DERIVADO da folga (e não cravado): INNER_H − 2·pad, em pixels já
-- convertidos — donde a folga acima e abaixo é EXACTAMENTE pad, a qualquer dpi, sem
-- restos de divisão. A faixa de perigo toma a altura PLENA (INNER_H), colando no alto e
-- no baixo, conforme o decreto do operador.
local INNER_H = dpi(mt.topbar_row_h) - 2 * dpi(mt.tagctl_edge)
local BTN     = INNER_H - 2 * dpi(mt.tagctl_btn_pad)
-- E o ÍCO deriva do botão, pela mesma razão. LEMMA DA COERÊNCIA DAS MEDIDAS (Braga Us):
-- misturar medida DERIVADA (o botão) com medida CRÚA (o íco, tagctl_btn_icon=9) é convidar
-- a que uma cresça mais que a outra a algum dpi — e foi o que se deu em prova sobre écran
-- de 81 dpi: BTN cahiu a 7px e o íco, crú, subiu a 8px; maior que o botão que o havia de
-- conter, o glypho ficou recortado a NADA, e os quatro botões appareceram VAZIOS. Derivado,
-- o íco é sempre menor que o botão, a qualquer dpi. Q.E.D.
local ICON    = math.max(1, BTN - dpi(2))

-- Gradiente vertical dos botões, urdido por Braga Us. Domínio: as duas côres-extremo.
-- Contra-domínio: a descripção de padrão linear que o wibox verte por gears.color.
local function btn_grad(a, b)
  return { type = "linear", from = { 0, 0 }, to = { 0, BTN }, stops = { { 0, a }, { 1, b } } }
end
-- Vestidos com o HORIZONTE (decreto do operador): repouso = poente apagado
-- (deep, tinta clara); hover = horizonte VIVO (tinta escura — inversão);
-- pressão = magenta pleno -> vermelho (o clarão do quadro solar).
local BTN_REST   = btn_grad(p.data4_deep, p.data3_deep)
local BTN_HOVER  = btn_grad(p.data4, p.data3)
local BTN_ACTIVE = btn_grad(p.glow_hot, p.data6)

-- Funcção fabril urdida pelo Doutor Braga Us. Domínio: o nome de um ícone SVG e a
-- acção (uma funcção) a executar ao clique. Contra-domínio: um botão chanfrado clicável
-- QUADRADO (28x28, por decreto do operador — quadrado, não rectangular), vestido com o
-- HORIZONTE: repouso poente-apagado com íco claro (glow_ice); hover horizonte vivo com
-- íco ESCURO (v975 — inversão da tinta sobre paradas claras); pressão magenta→vermelho.
-- Alvo de topo glow_ice@.35 e sombra de base bevel_lo@.6 (kit .tagctl__b). Rege por si
-- a figura do cursor e o invariante _preserve_colors.
local function make_button(icon_name, action)
  local img_rest  = icon.surface(icon_name, p.glow_ice) -- íco claro sobre o poente apagado
  local img_hover = icon.surface(icon_name, p.v975)     -- tinta escura sobre o horizonte vivo
  local ib = wibox.widget {
    image = img_rest, resize = true,
    forced_width = ICON, forced_height = ICON,   -- medida DERIVADA do botão (vide ICON, supra)
    widget = wibox.widget.imagebox,
  }
  local b = wibox.widget {
    -- Íco centrado nos DOUS eixos por align (expand="none" em cada), pela mesma razão que
    -- a fileira: o `place` não se mostrou fiel aqui, e o íco pendia ao topo do botão.
    {
      nil,
      { nil, ib, nil, expand = "none", layout = wibox.layout.align.horizontal },
      nil,
      expand = "none", layout = wibox.layout.align.vertical,
    },
    bg            = BTN_REST,
    shape         = BTN_CHAMFER,
    forced_width  = BTN,   -- quadrado, de lado DERIVADO (vide INNER_H/BTN, supra)
    forced_height = BTN,
    -- box-shadow inset: 1px de alvo no topo (glow_ice@.35) + 1px de sombra na base (bevel_lo@.6).
    bgimage = function(_, cr, w, h)
      local r, g, bl = p.rgb(p.glow_ice)
      cr:set_source_rgba(r, g, bl, 0.35); cr:rectangle(0, 0, w, dpi(1)); cr:fill()
      local r2, g2, b2 = p.rgb(p.bevel_lo)
      cr:set_source_rgba(r2, g2, b2, 0.6); cr:rectangle(0, h - dpi(1), w, dpi(1)); cr:fill()
    end,
    widget = wibox.container.background,
  }
  b._preserve_colors = true

  b:connect_signal("mouse::enter", function()
    b.bg = BTN_HOVER
    ib.image = img_hover
    local wb = mouse.current_wibox; if wb then wb.cursor = "hand1" end
  end)
  b:connect_signal("mouse::leave", function()
    b.bg = BTN_REST
    ib.image = img_rest
    local wb = mouse.current_wibox; if wb then wb.cursor = "left_ptr" end
  end)
  b:connect_signal("button::press", function() b.bg = BTN_ACTIVE end)
  b:connect_signal("button::release", function() b.bg = BTN_HOVER end)
  b:buttons(gears.table.join(awful.button({}, 1, function() action() end)))
  return b
end

-- Funcção-fábrica concebida pelo Doutor Braga Us. Recebe a tela (s) por domínio e
-- devolve por contra-domínio a concha "military-tech" com a faixa de perigo e os quatro
-- botões de governo, cada qual munido da sua acção. Firma-se o invariante
-- _preserve_colors sobre a concha externa (a orla), de sorte que a barra não lhe
-- adultere as cores próprias.
return function(s)
  -- ADD: nova tag denominada "NEW" nesta tela; incontinenti, torna-se a eleita.
  local add_button = make_button("add", function()
    awful.tag.add("NEW", {
      screen = s,
      layout = awful.layout.layouts[1] or awful.layout.suit.tile,
    }):view_only()
  end)

  -- DEL: suprime a tag eleita, conservando invariavelmente ao menos uma (postulado).
  local remove_button = make_button("remove", function()
    local t = s.selected_tag
    if t and #s.tags > 1 then
      t:delete()
    end
  end)

  -- MOVE LEFT: translada a tag corrente uma posição à esquerda (adstricta a [1, #tags]).
  local move_left_button = make_button("move_left", function()
    local t = s.selected_tag
    if t then
      local target = t.index - 1
      if target >= 1 and target <= #s.tags then
        awful.tag.move(target, t)
      end
    end
  end)

  -- MOVE RIGHT: translada a tag corrente uma posição à direita (adstricta a [1, #tags]).
  local move_right_button = make_button("move_right", function()
    local t = s.selected_tag
    if t then
      local target = t.index + 1
      if target >= 1 and target <= #s.tags then
        awful.tag.move(target, t)
      end
    end
  end)

  -- Faixa de perigo (kit .tagctl__haz) — paralelogramo de listras a 45º. Ora MAIS FINA
  -- (haz_w) e de altura PLENA (INNER_H): cola-se ao alto e ao baixo do miolo, por decreto
  -- do operador. É ella, sendo a peça mais alta da fileira, que fixa a altura da fila —
  -- donde os botões, cada um em seu invólucro de centragem, se centram contra a faixa.
  local haz = wibox.widget {
    bg = p.transparent,
    forced_width = dpi(mt.haz_w), forced_height = INNER_H,
    shape = function(cr, w, h) -- clip kit: polygon(2px 0, 100% 0, calc(100%-2px) 100%, 0 100%)
      cr:move_to(dpi(2), 0); cr:line_to(w, 0); cr:line_to(w - dpi(2), h); cr:line_to(0, h); cr:close_path()
    end,
    bgimage = function(_, cr, w, h)
      -- listras no LARANJA do poente (decreto do horizonte), sobre a treva bevel_lo.
      shapes.hazard(cr, w, h, { color = p.data3, color2 = p.bevel_lo, band = dpi(mt.haz_band), gap = dpi(mt.haz_band) })
    end,
    widget = wibox.container.background,
  }

  -- LEMMA DO INVÓLUCRO DE CENTRAGEM (Braga Us). O `fixed.horizontal` entrega a cada filho
  -- a altura PLENA da fila e o assenta em y=0 — isto é, ALINHA-OS AO TOPO. Ora, sendo a
  -- faixa de perigo agora de altura plena, ella fixa a fila em INNER_H, e os botões
  -- (menores) encostariam ao alto. Envolve-se pois cada botão n'um align.vertical de
  -- expand="none", que lhe dá a altura natural e o assenta em y=(H−h)/2. Q.E.D.
  local function vcenter(w)
    return wibox.widget { nil, w, nil, expand = "none", layout = wibox.layout.align.vertical }
  end

  -- Fileira do conteúdo (kit ordena [haz][+][-][‹][›]), afastada de tagctl_gap.
  local content_row = wibox.widget {
    haz,
    vcenter(add_button), vcenter(remove_button),
    vcenter(move_left_button), vcenter(move_right_button),
    spacing = dpi(mt.tagctl_gap),
    layout  = wibox.layout.fixed.horizontal,
  }

  -- Enchimento (kit .tagctl::before): fórma recuada de 1px, gradiente panel_hi→panel, com
  -- a malha hexagonal (::mesh) e o filete de brilho no topo (::after) pintados por bgimage.
  local inner = wibox.widget {
    {
      -- A fileira PREENCHE o miolo (a faixa de perigo cola no alto e no baixo); a centragem
      -- de cada botão faz-se dentro d'ella, por invólucro (vide `vcenter`, supra) — e não
      -- aqui, que centrar a fileira inteira impediria a faixa de tocar as duas orlas.
      content_row,
      left = dpi(mt.tagctl_pad_l), right = dpi(mt.tagctl_pad_r), -- 31 / 13 (a esquerda recebe a ponta da aba)
      widget = wibox.container.margin,
    },
    bg    = { type = "linear", from = { 0, 0 }, to = { 0, dpi(mt.topbar_row_h) }, stops = { { 0, p.panel_hi }, { 1, p.panel } } },
    shape = SHELL,
    bgimage = function(_, cr, w, h)
      -- ::mesh — malha hexagonal ténue (alpha .12 * opacity .5 = .06).
      shapes.hex_mesh(cr, w, h, { color = p.glow_core, alpha = 0.06, spacing = dpi(6) })
      -- ::after — filete de brilho no topo: um mini-HORIZONTE magenta→laranja→ø. Cae de
      -- 1.5px a tagctl_filet(1): a 1.5 elle consumia toda a folga acima dos botões, e o
      -- olho lia-os por «colados na margem de cima» ainda estando centrados. — Braga Us.
      cr:set_source(gears.color { type = "linear", from = { 0, 0 }, to = { w, 0 },
        stops = { { 0, p.data4 }, { 0.55, p.data3 }, { 1, p.a(p.data3, 0) } } })
      cr:rectangle(0, 0, w, dpi(mt.tagctl_filet)); cr:fill()
    end,
    widget = wibox.container.background,
  }

  -- Concha (kit .tagctl): a orla é o fundo line_base; o enchimento (inner) recúa de 1px
  -- (tagctl_edge) para lhe deixar transparecer a aresta chanfrada.
  local controls = wibox.widget {
    { inner, margins = dpi(mt.tagctl_edge), widget = wibox.container.margin },
    bg            = p.line_base,
    shape         = SHELL,
    forced_height = dpi(mt.topbar_row_h),
    widget        = wibox.container.background,
  }
  controls._preserve_colors = true

  return controls
end

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
