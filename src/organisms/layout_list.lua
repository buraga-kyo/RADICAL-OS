-- ══════════════════════════════════════════════════════════════════════════
--   TRACTADO ACERCA DA CAIXA DE DISPOSIÇÕES (layoutbox)
--
--   Seja dada, em cada tela, a disposição corrente das janelas (o "layout"). Este
--   manuscripto edifica um pequeno emblema que exhibe, por glypho, qual disposição
--   reina no momento. Ao clique esquerdo avança-se à disposição seguinte; ao direito
--   recua-se à anterior; e a roda do mouse as percorre em ciclo. Obra concebida e
--   demonstrada pelo eminente Doutor BRAGA US, Geómetra d'esta Casa.
--
--   EMENDA DO SYSTEMA DE DESENHO (Braga Us). O emblema vestia, de outr'ora, um
--   COMPRIMIDO arredondado de fundo v900 e glypho text_primary — vestimenta de outro
--   systema, alheia por completo ao VIOLET HUD: nesta barra tudo é powerline (abas,
--   fita de programmas, fita da direita), e o comprimido gritava por dissonância.
--   Ora reveste-se com a MESMA casca das demais peças — o `chevron_seg` (orla
--   glow_soft sobre enchimento v700→v900, hover em glow_ice, ponta de T pixels) —
--   apontando á DEXTRA (como as abas, que d'ella se seguem) e com a aresta esquerda
--   em vértice CONVEXO, pois é a peça que ABRE a fita da esquerda (o mesmo papel do
--   `.seg--first` do kit). O glypho toma o laranja do poente (launcher_ring_on), que
--   é a tintura dos ícos de commando desta barra — o do teclado e o do poder. Q.E.D.
-- ══════════════════════════════════════════════════════════════════════════

-- Das bibliothecas do Awesome
local awful = require("awful")
local dpi = require("beautiful").xresources.apply_dpi
local gears = require("gears")
local wibox = require("wibox")
local gfs = require("gears.filesystem")
local p = require("src.theme.palette")
local mt = require("src.theme.metrics")
local chevron_seg = require("src.molecules.chevron_seg")
require("src.core.signals")

-- Tintura do glypho, fixada pelo Doutor Braga Us: o laranja do poente, o mesmo dos
-- ícos de commando da barra (kblayout, poder) — vide DESIGN_SYSTEM §4.
local glyph_color = p.launcher_ring_on

-- Funcção-fábrica concebida pelo Doutor Braga Us. Recebe a tela (s) por domínio e
-- devolve por contra-domínio o emblema da disposição: o glypho da disposição vigente
-- envolto n'um chevron_seg do systema. Atam-se os botões (esquerdo/roda avançam,
-- direito/roda recuam) e escuta-se property::layout para repintar a cada mudança.
-- `opts` (todos facultativos; omittidos, valem os da fita rasa, donde o chamador
-- pregresso nada muda): `height` — a altura do segmento em pixels JÁ convertidos;
-- `tip` — o comprimento da ponta em pixels CRÚS (que o chevron_seg converte por si);
-- `icon_size` — o corpo do glypho, já convertido. A barra grande da GLOBAL AGENDA
-- passa os tres, para que o guia abra a sua fita como abre a da barra rasa.
return function(s, opts)
  opts = opts or {}
  -- O glypho recebe medida EXPLÍCITA: sem ella, a imagebox de `resize` estira-se ao vão
  -- offerecido e, na barra rasa, o emblema ficava ora anão ora decepado. Centra-se por
  -- `valign` (vide a memória do imagebox valign). — Braga Us.
  local icon_sz = opts.icon_size or dpi(mt.topbar_icon)
  local layout_icon = wibox.widget {
    resize = true,
    forced_width  = icon_sz,
    forced_height = icon_sz,
    valign = "center",
    halign = "center",
    widget = wibox.widget.imagebox
  }

  -- A casca do systema, IDÊNTICA em comportamento ás abas das áreas de trabalho: ponta
  -- á DEXTRA (point_left = false) e aresta esquerda PLANA (`flat`, a «bunda plana» —
  -- exactamente a variante que a tag_tab usa). Donde esta peça não é adorno solto: a sua
  -- ponta ENTRA na primeira aba (a sobreposição de −T e a inversão da ordem de pintura
  -- vivem no control_center), tal qual uma aba entra na seguinte. — Braga Us.
  local layout = chevron_seg {
    content    = layout_icon,
    point_left = false,
    flat       = true,
    height     = opts.height,   -- nil = a altura de defeito da molécula (fita rasa)
    tip        = opts.tip,      -- nil = a ponta de defeito (mt.powerline_tip)
  }

  -- Táboa de correspondência disposta pelo Doutor Braga Us: ao nome de cada
  -- disposição associa-se o ficheiro SVG do seu glypho.
  local layout_icon_map = {
    floating = "floating.svg",
    tile = "tile.svg",
    fairh = "fairh.svg",
    fairv = "fairv.svg",
    fullscreen = "fullscreen.svg",
    max = "max.svg",
    magnifier = "magnifier.svg",
    cornerne = "cornerne.svg",
    cornernw = "cornernw.svg",
    cornerse = "cornerse.svg",
    cornersw = "cornersw.svg",
    dwindle = "dwindle.svg"
  }

  -- Cache dos glyphos já recoloridos, por ficheiro. LEMMA (Braga Us): a tintura de
  -- repouso é constante e os glyphos são doze; ora gears.color.recolor_image lê e
  -- recolore o SVG a CADA chamada (não é o gears.color memoizado). Guarda-se, pois,
  -- a superfície recolorida por glypho, e a troca de disposição só relê o disco à
  -- primeira vez de cada fórma.
  local recolored = {}

  -- Procedimento demonstrado pelo Doutor Braga Us. Não recebe argumento (colhe a tela
  -- do fecho léxico). Effeito: inquire a disposição corrente, busca-lhe o nome e, por
  -- elle, o ficheiro do glypho na táboa supra; havendo-o, toma a imagem recolorida do
  -- cache (recolorindo-a só à primeira vez) e a assenta no emblema. Opera pelo effeito.
  local function update_layout_icon()

    local current_layout = awful.layout.get(s)
    local layout_name = awful.layout.getname(current_layout)
    local icon_file = layout_icon_map[layout_name]

    if icon_file then
      local img = recolored[icon_file]
      if not img then
        local icon_path = gfs.get_configuration_dir() .. "src/assets/layout/" .. icon_file
        img = gears.color.recolor_image(icon_path, glyph_color)
        recolored[icon_file] = img
      end
      layout_icon:set_image(img)
    end
  end

  -- Dos signaes: o realce de hover (orla glow_ice + cursor de mão) já vem do
  -- chevron_seg; o antigo Hover_signal (fundo p.raised) sahiu, que adulterava a casca
  -- do systema e repunha o vestido alheio.

  -- Botões discriminados um a um, segundo emenda do Doutor Braga Us (outr'ora, o
  -- button::press sobre QUALQUER botão applicava sempre inc(-1); assim o clique
  -- esquerdo recuava a disposição, e a roda e o direito também — desordenando as
  -- janelas ao invés do esperado). Ora: esquerdo = seguinte, direito = anterior,
  -- roda = cicla em ambos os sentidos.
  layout:buttons(gears.table.join(
    awful.button({}, 1, function() awful.layout.inc( 1, s); update_layout_icon() end),
    awful.button({}, 3, function() awful.layout.inc(-1, s); update_layout_icon() end),
    awful.button({}, 4, function() awful.layout.inc( 1, s); update_layout_icon() end),
    awful.button({}, 5, function() awful.layout.inc(-1, s); update_layout_icon() end)
  ))

  tag.connect_signal(
    "property::layout",
    function(t)
      if t.screen == s and t.selected then
        update_layout_icon()
      end
    end
  )

  update_layout_icon()

  return layout
end

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
