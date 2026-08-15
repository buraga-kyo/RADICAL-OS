-- ══════════════════════════════════════════════════════════════════════════
--  src/organisms/game_topbar.lua — A BARRA GRANDE DO GAME MODE
--  Da penna do professor BRAGA US.
--
--  A barra do TOPO da GLOBAL AGENDA (48px por defeito): as áreas de trabalho
--  em abas powerline GRANDES, o wordmark Xirod, o relógio HH:MM:SS e o botão
--  do poder — a moldura suncore de outr'ora, em corpo pleno, SÓ n'esta tag.
--
--  POSTULADOS:
--   * SEM STRUTS (wibox type "menu", como o deck): a agenda é claustro sem
--     janellas — nada ha que reservar, e a barra rasa das demais tags fica
--     tal e qual (as suas seis âncoras de popup nem sabem d'esta barra).
--   * As abas nascem de awful.widget.taglist — a MESMA maquinaria de signaes
--     da taglist compacta (selected/name/activated/tagged/urgent) — donde as
--     tags "NEW" forjadas por Super+número (bind_to_tags) apparecem aqui por
--     construcção, sem fio algum á mão. Pool próprio de abas por tag (chaves
--     fracas), jamais partilhado com o pool da taglist rasa.
--   * SEM systray (singleton duro do wibox — não vive em duas barras) e sem
--     lozangos de dashboard na v1 (a telemetria plena mora no deck, infra).
--   * O relógio de 1s só bate entre api:start() e api:stop() (zero CPU fóra
--     da tag). A ordem de pintura das abas INVERTE-SE como na taglist rasa
--     (esquerda por cima), vide o escólio d'aquelle manuscripto.
-- ══════════════════════════════════════════════════════════════════════════

local awful = require("awful")
local gears = require("gears")
local wibox = require("wibox")
local dpi   = require("beautiful.xresources").apply_dpi
local p     = require("src.theme.palette")
local ft    = require("src.theme.typography")
local shapes       = require("src.tools.shapes")
local chevron_seg  = require("src.molecules.chevron_seg")
local list_buttons = require("src.tools.list_buttons")
local Icon         = require("src.tools.icons")
local tag_icon     = require("src.tools.tag_icons")   -- táboa única nome-da-tag -> glypho

local GM    = (user_vars and user_vars.game_mode) or {}
local BAR_H = dpi(tonumber(GM.topbar_h) or 48)
local TAB_H = BAR_H - dpi(8)
local TIP   = 14 -- px crus (chevron_seg applica dpi); proporcional á aba alta
local ICON_SZ = dpi(20) -- íco da aba: metade da aba de 40, á maneira do poder

-- o horizonte do poente (a mesma quaterna da tag_tab eleita / dos lozangos)
local HORIZON_ON  = { stops = { { 0, p.data4 },      { 1, p.data3 } } }
local EDGE_REST   = p.glow_soft

return function(s, opts)
  opts = opts or {}
  local geo = s.geometry

  -- ── AS ABAS GRANDES (pool por tag, chaves fracas) ─────────────────────────
  -- DO RÓTULO DA ABA (decreto do operador): «só o nome da área de trabalho com o
  -- ícone, sem o // e o número». Sahiu, pois, o «%02d // » que precedia o nome, e
  -- em seu logar entra o ÍCO da área — o mesmo glypho que a fita rasa lhe dá, pela
  -- táboa única de src/tools/tag_icons.lua. O íco recolora-se com o estado, como o
  -- texto: claro (glow_ice) em repouso, ESCURO (v975) sobre o horizonte da eleita.
  local tabs = setmetatable({}, { __mode = "k" })
  local function tab_for(t)
    local e = tabs[t]
    if not e then
      local ico = wibox.widget {
        resize        = true,
        forced_width  = ICON_SZ,
        forced_height = ICON_SZ,
        valign        = "center",
        halign        = "center",
        widget        = wibox.widget.imagebox,
      }
      local tb = wibox.widget {
        text   = "",
        font   = ft.game_tag,   -- Xirod (vide typography: desvio deliberado do DS §4)
        valign = "center",
        widget = wibox.widget.textbox,
      }
      local row = wibox.widget {
        ico, tb,
        spacing = dpi(8),
        layout  = wibox.layout.fixed.horizontal,
      }
      local fg_wrap = wibox.widget { row, fg = p.glow_ice, widget = wibox.container.background }
      local seg = chevron_seg {
        content    = fg_wrap,
        height     = TAB_H,
        tip        = TIP,
        point_left = false,
        flat       = false, -- socket: recebe a ponta da vizinha (a 1ª pinta por cima)
        fill_on    = HORIZON_ON,
        edge_off   = EDGE_REST,
        on_click   = function() t:view_only() end,
      }
      e = { seg = seg, tb = tb, fg = fg_wrap, ico = ico }
      tabs[t] = e
    end
    return e
  end

  -- inversão da ordem de PINTURA (posições intactas): a aba mais á esquerda
  -- pinta por último — por cima da vizinha — como na taglist rasa (q.v.).
  local base = wibox.layout.fixed.horizontal()
  local fixed_layout = base.layout
  function base:layout(ctx, width, height)
    local res = fixed_layout(self, ctx, width, height)
    for i = 1, math.floor(#res / 2) do
      res[i], res[#res - i + 1] = res[#res - i + 1], res[i]
    end
    return res
  end

  local list = awful.widget.taglist(
    s,
    awful.widget.taglist.filter.all,
    list_buttons.taglist(),
    {},
    function(widget, buttons, _, _, objects)
      widget:reset()
      widget:set_spacing(-dpi(TIP))
      for _, t in ipairs(objects) do
        local e = tab_for(t)
        -- só o NOME (sem índice nem «//»), e o íco da área ao lado, ambos na tinta
        -- do estado — que a superfície do íco se colhe do cache por (nome|côr).
        local ink = t.selected and p.v975 or p.glow_ice -- inversão da tinta sobre o horizonte vivo
        e.tb.text   = string.upper(t.name or "")
        e.fg.fg     = ink
        e.ico.image = Icon.surface(tag_icon(t.name), ink)
        e.seg:set_active(t.selected)
        e.seg:buttons(require("src.tools.list_buttons").create(buttons, t))
        widget:add(e.seg)
      end
    end,
    base
  )
  list._preserve_colors = true

  -- ── A FITA ESQUERDA: GUIA DE LEIAUTES + ABAS + CONCHA DE GOVERNO ──────────
  -- Decreto do operador: «o menu de acções dos desktops na GLOBAL AGENDA» e «o widget
  -- de layout das áreas de trabalho ANTES dos widgets de área de trabalho». Compõe-se,
  -- pois, a mesma fita da barra rasa, em corpo pleno: o guia abre-a (aresta esquerda
  -- plana, ponta á dextra), as abas seguem-se e a concha remata.
  -- A LEI DA TESSELAÇÃO é a mesma que o control_center demonstra, em dous lances:
  --   (1) SOBREPOSIÇÃO — cada membro recúa a ponta do anterior (−TIP para as abas;
  --       −(TIP+2) para a concha, que recebe a ponta da última aba sob o seu chanfro);
  --   (2) ORDEM DE PINTURA INVERTIDA — a lista de collocações reverte-se, donde o
  --       membro mais á ESQUERDA pinta por ÚLTIMO (logo, por CIMA). Sem isto, a aresta
  --       plana do vizinho cobriria a ponta e ver-se-iam rectângulos costurados.
  local layout_lead = require("src.organisms.layout_list")(s, {
    height = TAB_H, tip = TIP, icon_size = ICON_SZ,
  })
  local tagctl = require("src.organisms.tag_controls")(s, { height = TAB_H })

  local left_row = wibox.layout.fixed.horizontal()
  left_row.spacing = 0
  left_row:add(layout_lead)
  left_row:add(wibox.widget { list,   left = -dpi(TIP),     widget = wibox.container.margin })
  left_row:add(wibox.widget { tagctl, left = -dpi(TIP + 2), widget = wibox.container.margin })
  do
    local native_layout = left_row.layout
    function left_row:layout(ctx, width, height)
      local res = native_layout(self, ctx, width, height)
      for i = 1, math.floor(#res / 2) do
        res[i], res[#res - i + 1] = res[#res - i + 1], res[i]
      end
      return res
    end
  end

  -- ── O WORDMARK (Xirod) ao centro ──────────────────────────────────────────
  local wordmark = wibox.widget {
    text   = "RADICAL // GAME MODE",
    font   = ft.game_wordmark,
    valign = "center",
    align  = "center", -- o slot do meio do align estica o child; o textbox centra o texto
    widget = wibox.widget.textbox,
  }
  local wordmark_fg = wibox.widget { wordmark, fg = p.a(p.glow_soft, 0.55), widget = wibox.container.background }

  -- ── O RELÓGIO HH:MM:SS (1s, regido por start/stop) ────────────────────────
  local clock_tb = wibox.widget {
    text   = "--:--:--",
    font   = ft.game_clock,
    valign = "center",
    widget = wibox.widget.textbox,
  }
  local clock_seg = chevron_seg {
    content = wibox.widget { clock_tb, fg = p.glow_ice, widget = wibox.container.background },
    height  = TAB_H,
    tip     = TIP,
    point_left = true,
    hover   = false,
  }
  -- O pulso de 1s serve a DUAS peças: o relógio (que muda a cada batida) e o
  -- calendário (que só muda á meia-noite, e por isso se guarda por marca própria).
  -- `refresh_cal` declara-se adiante; o fecho colhe-o por upvalue, donde a
  -- declaração local há-de preceder esta linha. — Braga Us.
  local refresh_cal
  local clock_timer = gears.timer {
    timeout   = 1,
    autostart = false,
    callback  = function()
      clock_tb.text = os.date("%H:%M:%S")
      refresh_cal()
    end,
  }

  -- ── O PODER (terminus da fita direita) ────────────────────────────────────
  local power_seg = chevron_seg {
    content = wibox.widget {
      -- Glypho GROSSO (o mesmo que a barra rasa adoptou): o de origem traça o annel com
      -- duas unidades sobre vinte e quatro e, ainda a vinte pixels, lê-se magro ao lado
      -- das abas de corpo pleno. Corpo 22 sobre aba de 40 — que aqui ha altura de sobra.
      Icon("power_bold", { size = dpi(22), color = p.launcher_ring_on or p.data3 }),
      valign = "center",
      widget = wibox.container.place,
    },
    height     = TAB_H,
    tip        = TIP,
    point_left = true,
    -- REMATE PLANO, como o da barra rasa (decreto do operador: «o widget de power no
    -- mesmo estilo que o da DESENVOLVIMENTO»). Com o vértice convexo de outr'ora,
    -- sómente o bico tocava a orla, e as duas diagonaes abriam ali dous triangulos de
    -- fundo. Ora o flanco direito é recto em x = w e, sendo NULLA a guarnição direita
    -- da barra (vide infra), coincide com a última columna de pixels do écran.
    flat       = true,
    on_click   = function() awesome.emit_signal("module::powermenu:show") end,
  }

  -- ── A BANDEJA, O CALENDÁRIO E O ARRANJO DO TECLADO ────────────────────────
  -- Decreto do operador: os «apps abertos em segundo plano», o calendário e o arranjo
  -- do teclado hão-de morar AQUI (sahiram todos tres da barra rasa). Cada qual em
  -- corpo pleno, pelos campos de instância que os commits anteriores lhes abriram.
  local tray = require("src.organisms.systray")(s, { base_size = dpi(22), pad = dpi(4) })
  local tray_seg = chevron_seg {
    content = tray, height = TAB_H, tip = TIP, point_left = true, hover = false,
  }

  local cal_leaf  = require("src.atoms.cal_leaf")
  local leaf      = cal_leaf { width = dpi(26), height = dpi(28), font = ft.game_pill }
  local cal_month = wibox.widget {
    text = "", font = ft.game_pill, valign = "center", widget = wibox.widget.textbox,
  }
  local cal_seg = chevron_seg {
    content = wibox.widget {
      { leaf, cal_month, spacing = dpi(8), layout = wibox.layout.fixed.horizontal },
      fg = p.glow_ice, widget = wibox.container.background,
    },
    height = TAB_H, tip = TIP, point_left = true, hover = false,
  }
  -- Sem relógio próprio: o pulso de 1s da barra (infra) chama este refresco, e a
  -- marca de dia+mez trava a reescripta — donde o texto se toca uma vez por dia.
  local cal_stamp
  function refresh_cal()          -- (o `local` está declarado junto ao relógio, supra)
    local stamp = os.date("%d|%b")
    if stamp == cal_stamp then return end
    cal_stamp = stamp
    leaf:set_day(os.date("%d"))
    cal_month:set_text(string.upper(os.date("%b")))
  end

  local kb = require("src.molecules.kblayout")(s, {
    flag_w = dpi(26), flag_h = dpi(18), gap = dpi(8), text_role = "game_pill",
  })
  local kb_seg = chevron_seg {
    content  = kb, height = TAB_H, tip = TIP, point_left = true,
    on_click = function() awesome.emit_signal("kblayout::toggle") end,
  }

  -- A FITA DIREITA no feitio EXACTO da barra rasa (control_center): fixed de
  -- spacing ZERO e tuck NEGATIVO no flanco do filho seguinte — jamais spacing
  -- negativo no fixed com invólucro por fóra, que EMUDECIA a pintura do
  -- primeiro filho (bisecção no Xephyr: place/align sobre fixed{-tip} = relógio
  -- mudo; o mesmo fixed cru pinta). A centragem vertical é margin top de
  -- (BAR_H-TAB_H)/2 por filho — margin é o invólucro fiel da casa. — Braga Us.
  -- A BANDEJA occulta-se INTEIRA (invólucro e tudo) quando nenhum programma alli
  -- deposita íco: um invólucro invisível mede zero e leva comsigo o seu tuck, ao
  -- passo que um seg vazio deixaria uma casca de quarenta pixels de nada.
  local V_OFF = math.floor((BAR_H - TAB_H) / 2)
  local tray_wrap = wibox.widget {
    tray_seg, top = V_OFF, bottom = V_OFF, widget = wibox.container.margin,
  }
  local function upd_tray() tray_wrap.visible = (awesome.systray() or 0) > 0 end
  upd_tray()
  awesome.connect_signal("systray::update", upd_tray)

  local right = wibox.widget {
    tray_wrap,
    { cal_seg,   top = V_OFF, bottom = V_OFF, left = -dpi(TIP), widget = wibox.container.margin },
    { kb_seg,    top = V_OFF, bottom = V_OFF, left = -dpi(TIP), widget = wibox.container.margin },
    { clock_seg, top = V_OFF, bottom = V_OFF, left = -dpi(TIP), widget = wibox.container.margin },
    { power_seg, top = V_OFF, bottom = V_OFF, left = -dpi(TIP), widget = wibox.container.margin },
    spacing = 0,
    layout  = wibox.layout.fixed.horizontal,
  }

  -- ── A BARRA ───────────────────────────────────────────────────────────────
  local bar = wibox {
    screen  = s,
    type    = "menu",
    visible = false,
    ontop   = false,
    x       = geo.x,
    y       = geo.y,
    width   = geo.width,
    height  = BAR_H,
    bg      = p.a(p.base, p.alpha.bar),
  }
  -- CENTRAGEM VERTICAL pelo centrador do chevron_seg (immune á JANELA DA
  -- MORTE do align expand="none", que perdia o meio quando o fit caía no vão
  -- (h-2, h) — era ISSO que emudecia o relógio; vide o lemma na molécula).
  local vcenter = chevron_seg.vcenter
  bar:setup {
    {
      {
        vcenter(left_row),
        vcenter(wordmark_fg),
        right, -- CRUA no slot (vide o escólio da fita direita, supra)
        expand = "inside",
        layout = wibox.layout.align.horizontal,
      },
      -- GUARNIÇÃO ZERO, como na barra rasa: a peça que ABRE a fita (o guia de leiautes,
      -- de aresta plana) assenta em x=0, e a que a FECHA (o poder, ora de remate plano)
      -- toca a orla direita por toda a sua altura. Dez pixels de nada em cada flanco
      -- faziam a fita parecer solta em vez de encastrada. — Braga Us.
      left = 0, right = 0,
      widget = wibox.container.margin,
    },
    {
      -- a régua do HORIZONTE na orla INFERIOR (a que encara o baralho)
      nil, nil,
      {
        forced_height = dpi(2),
        bg = gears.color {
          type = "linear", from = { 0, 0 }, to = { geo.width, 0 },
          stops = { { 0, p.data4 }, { 1, p.data3 } },
        },
        widget = wibox.container.background,
      },
      expand = "inside",
      layout = wibox.layout.align.vertical,
    },
    layout = wibox.layout.stack,
  }

  -- a roda sobre a barra também navega o baralho da agenda
  if opts.deck_step then
    bar:buttons(gears.table.join(
      awful.button({}, 4, function() opts.deck_step(-1) end),
      awful.button({}, 5, function() opts.deck_step(1) end),
      awful.button({}, 2, function() if opts.deck_home then opts.deck_home() end end)
    ))
  end

  local function on_geometry()
    geo = s.geometry
    bar.x, bar.y, bar.width = geo.x, geo.y, geo.width
  end
  s:connect_signal("property::geometry", on_geometry)

  -- ── A API DO GAME_MODE ────────────────────────────────────────────────────
  local api = { bar = bar, clock_tb = clock_tb }

  function api:start()
    clock_tb.text = os.date("%H:%M:%S") -- acerta ANTES de mostrar (sem "--:--:--" á vista)
    refresh_cal()                       -- e o mesmo para a fôlha do calendário
    if not clock_timer.started then clock_timer:start() end
    bar.visible = true
  end

  function api:stop()
    if clock_timer.started then clock_timer:stop() end
    bar.visible = false
  end

  function api:destroy()
    self:stop()
    s:disconnect_signal("property::geometry", on_geometry)
  end

  return api
end
-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
