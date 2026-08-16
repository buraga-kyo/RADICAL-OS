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

-- ── DAS MEDIDAS DERIVADAS, ORA POR INSTÂNCIA (Braga Us) ─────────────────────
-- `inner_h` é a altura ÚTIL da concha: a fita que a hospeda menos as duas arestas de
-- 1px. `btn` é o lado do botão, DERIVADO da folga (e não cravado): inner_h − 2·pad, em
-- pixels já convertidos — donde a folga acima e abaixo é EXACTAMENTE pad, a qualquer
-- dpi, sem restos de divisão. A faixa de perigo toma a altura PLENA, colando no alto e
-- no baixo, conforme o decreto do operador.
-- LEMMA DA COERÊNCIA DAS MEDIDAS (Braga Us): o ÍCO deriva do botão pela mesma razão.
-- Misturar medida DERIVADA (o botão) com medida CRÚA (o íco, tagctl_btn_icon=9) é
-- convidar a que uma cresça mais que a outra a algum dpi — e foi o que se deu em prova
-- sobre écran de 81 dpi: o botão cahiu a 7px e o íco, crú, subiu a 8px; maior que o
-- botão que o havia de conter, o glypho ficou recortado a NADA, e os quatro botões
-- appareceram VAZIOS. Derivado, o íco é sempre menor que o botão. Q.E.D.
-- POR QUE POR INSTÂNCIA: a concha servia sómente á fita rasa de 18px, e as medidas
-- eram constantes do módulo. Ora a barra grande da GLOBAL AGENDA reclama a MESMA
-- concha em corpo pleno (abas de 40px); d'onde as medidas hão-de nascer da altura
-- pedida, e não de um token global. É o mesmo remédio que o chevron_seg já adopta
-- com o seu `height`/`tip` por instância.
-- ── DA ESCALA DAS PROPORÇÕES (emenda de Braga Us) ───────────────────────────
-- Não basta derivar da altura o botão e o íco: as demais medidas — a folga do botão,
-- a largura da faixa de perigo, as guarnições e o intervallo — continuavam CRÁVADAS
-- nos tokens da fita rasa, que foram talhados para dezoito pixels. Erguida a concha a
-- quarenta, as razões desandaram todas: o botão, cuja folga é constante, engordava até
-- encher a concha (32 sobre 38); a faixa, de cinco pixels, adelgaçava de 31 para 13
-- centésimos da altura; e a guarnição esquerda, de vinte, mal sobrava do recúo de
-- dezesseis com que a concha se mete sob a última aba — donde o «início do menu»
-- parecia decepado. Foi o que o operador viu, e com razão.
--   POSTULADO: seja k = altura_pedida / altura_da_fita_rasa. Toda medida secundária
--   se multiplica por k, de sorte que a concha grande seja SEMELHANTE á pequena — a
--   mesma figura, ampliada, e não a mesma figura com miudezas fóra de escala.
--   INVARIANTE: sendo k = 1 (a fita rasa), devolve-se dpi(v) TAL E QUAL, sem
--   arredondamento algum — donde o chamador pregresso conserva o resultado
--   byte-a-byte, a qualquer dpi, inclusive nos que produzem fracções. Q.E.D.
local function dims_for(row_h)
  local k = row_h / dpi(mt.topbar_row_h)
  local function sc(v)
    local px = dpi(v)
    if k == 1 then return px end
    return math.max(1, math.floor(px * k + 0.5))
  end
  local inner_h = row_h - 2 * dpi(mt.tagctl_edge)
  local btn     = inner_h - 2 * sc(mt.tagctl_btn_pad)
  -- Gradiente vertical dos botões. Domínio: as duas côres-extremo. Contra-domínio: a
  -- descripção de padrão linear que o wibox verte por gears.color. Vestidos com o
  -- HORIZONTE (decreto do operador): repouso = poente apagado (deep, tinta clara);
  -- hover = horizonte VIVO (tinta escura — inversão); pressão = magenta -> vermelho.
  local function grad(a, b)
    return { type = "linear", from = { 0, 0 }, to = { 0, btn }, stops = { { 0, a }, { 1, b } } }
  end
  return {
    row_h = row_h, inner_h = inner_h, btn = btn,
    icon = math.max(1, btn - sc(2)),   -- o recúo do íco escala com o resto (vide supra)
    haz_w = sc(mt.haz_w), haz_band = sc(mt.haz_band),
    pad_l = sc(mt.tagctl_pad_l), pad_r = sc(mt.tagctl_pad_r), gap = sc(mt.tagctl_gap),
    rest = grad(p.data4_deep, p.data3_deep),
    hover = grad(p.data4, p.data3),
    active = grad(p.glow_hot, p.data6),
  }
end

-- Funcção fabril urdida pelo Doutor Braga Us. Domínio: o nome de um ícone SVG e a
-- acção (uma funcção) a executar ao clique. Contra-domínio: um botão chanfrado clicável
-- QUADRADO (28x28, por decreto do operador — quadrado, não rectangular), vestido com o
-- HORIZONTE: repouso poente-apagado com íco claro (glow_ice); hover horizonte vivo com
-- íco ESCURO (v975 — inversão da tinta sobre paradas claras); pressão magenta→vermelho.
-- Alvo de topo glow_ice@.35 e sombra de base bevel_lo@.6 (kit .tagctl__b). Rege por si
-- a figura do cursor e o invariante _preserve_colors.
local function make_button(icon_name, action, dm)
  local img_rest  = icon.surface(icon_name, p.glow_ice) -- íco claro sobre o poente apagado
  local img_hover = icon.surface(icon_name, p.v975)     -- tinta escura sobre o horizonte vivo
  local ib = wibox.widget {
    image = img_rest, resize = true,
    forced_width = dm.icon, forced_height = dm.icon,   -- medida DERIVADA do botão (vide dims_for, supra)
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
    bg            = dm.rest,
    shape         = BTN_CHAMFER,
    forced_width  = dm.btn,   -- quadrado, de lado DERIVADO (vide dims_for, supra)
    forced_height = dm.btn,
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
    b.bg = dm.hover
    ib.image = img_hover
    local wb = mouse.current_wibox; if wb then wb.cursor = "hand1" end
  end)
  b:connect_signal("mouse::leave", function()
    b.bg = dm.rest
    ib.image = img_rest
    local wb = mouse.current_wibox; if wb then wb.cursor = "left_ptr" end
  end)
  b:connect_signal("button::press", function() b.bg = dm.active end)
  b:connect_signal("button::release", function() b.bg = dm.hover end)
  b:buttons(gears.table.join(awful.button({}, 1, function() action() end)))
  return b
end

-- Funcção-fábrica concebida pelo Doutor Braga Us. Recebe a tela (s) por domínio e
-- devolve por contra-domínio a concha "military-tech" com a faixa de perigo e os quatro
-- botões de governo, cada qual munido da sua acção. Firma-se o invariante
-- _preserve_colors sobre a concha externa (a orla), de sorte que a barra não lhe
-- adultere as cores próprias.
return function(s, opts)
  -- `opts.height`: a altura da fita que hospeda a concha. Omittida, vale a fita rasa —
  -- donde o chamador pregresso (control_center) nada muda. A barra grande da GLOBAL
  -- AGENDA passa a altura da sua aba, e a concha inteira cresce por derivação.
  local dm = dims_for((opts and opts.height) or dpi(mt.topbar_row_h))

  -- ADD: nova tag denominada "NEW" nesta tela; incontinenti, torna-se a eleita.
  local add_button = make_button("add", function()
    awful.tag.add("NEW", {
      screen = s,
      layout = awful.layout.layouts[1] or awful.layout.suit.tile,
    }):view_only()
  end, dm)

  -- DEL: suprime a tag eleita, conservando invariavelmente ao menos uma (postulado).
  local remove_button = make_button("remove", function()
    local t = s.selected_tag
    if t and #s.tags > 1 then
      t:delete()
    end
  end, dm)

  -- MOVE LEFT: translada a tag corrente uma posição à esquerda (adstricta a [1, #tags]).
  local move_left_button = make_button("move_left", function()
    local t = s.selected_tag
    if t then
      local target = t.index - 1
      if target >= 1 and target <= #s.tags then
        awful.tag.move(target, t)
      end
    end
  end, dm)

  -- MOVE RIGHT: translada a tag corrente uma posição à direita (adstricta a [1, #tags]).
  local move_right_button = make_button("move_right", function()
    local t = s.selected_tag
    if t then
      local target = t.index + 1
      if target >= 1 and target <= #s.tags then
        awful.tag.move(target, t)
      end
    end
  end, dm)

  -- Faixa de perigo (kit .tagctl__haz) — paralelogramo de listras a 45º. Ora MAIS FINA
  -- (haz_w) e de altura PLENA (dm.inner_h): cola-se ao alto e ao baixo do miolo, por decreto
  -- do operador. É ella, sendo a peça mais alta da fileira, que fixa a altura da fila —
  -- donde os botões, cada um em seu invólucro de centragem, se centram contra a faixa.
  local haz = wibox.widget {
    bg = p.transparent,
    forced_width = dm.haz_w, forced_height = dm.inner_h,
    shape = function(cr, w, h) -- clip kit: polygon(2px 0, 100% 0, calc(100%-2px) 100%, 0 100%)
      cr:move_to(dpi(2), 0); cr:line_to(w, 0); cr:line_to(w - dpi(2), h); cr:line_to(0, h); cr:close_path()
    end,
    bgimage = function(_, cr, w, h)
      -- listras no LARANJA do poente (decreto do horizonte), sobre a treva bevel_lo.
      shapes.hazard(cr, w, h, { color = p.data3, color2 = p.bevel_lo, band = dm.haz_band, gap = dm.haz_band })
    end,
    widget = wibox.container.background,
  }

  -- LEMMA DO INVÓLUCRO DE CENTRAGEM (Braga Us). O `fixed.horizontal` entrega a cada filho
  -- a altura PLENA da fila e o assenta em y=0 — isto é, ALINHA-OS AO TOPO. Ora, sendo a
  -- faixa de perigo agora de altura plena, ella fixa a fila em dm.inner_h, e os botões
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
    spacing = dm.gap,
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
      left = dm.pad_l, right = dm.pad_r, -- a esquerda recebe a ponta da aba (ambas escalam com a altura)
      widget = wibox.container.margin,
    },
    bg    = { type = "linear", from = { 0, 0 }, to = { 0, dm.row_h }, stops = { { 0, p.panel_hi }, { 1, p.panel } } },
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
    forced_height = dm.row_h,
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
