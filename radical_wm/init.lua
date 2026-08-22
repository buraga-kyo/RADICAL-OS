-- ══════════════════════════════════════════════════════════════════════════
--   TRATADO DA COMPOSIÇÃO DA BARRA DE ESTADO — radical_wm/init.lua
-- ══════════════════════════════════════════════════════════════════════════
-- Seja dado o systema de janellas AwesomeWM. Neste manuscripto se demonstra a
-- composição da barra de estado (statusbar): a congregação, por cada écran, de
-- todos os widgets, módulos e organismos que ao olho se apresentam. Considere-se
-- este ficheiro o ponto de reunião onde as partes discretas se ajuntam em um só
-- todo continuo e visível.
-- POSTULADO: cada écran recebe as suas tags; sómente o écran primário recebe a
-- composição integral do violeta-HUD (barras, painéis, docas). Q.E.D. na
-- leitura que segue.
-- Compêndio urdido com method pelo insigne geómetra Braga Us.
-- ══════════════════════════════════════════════════════════════════════════
local awful = require("awful")
local dpi = require("beautiful").xresources.apply_dpi
local mt = require("src.theme.metrics")
local geometria_valhalla = require("src.theme.geometria_valhalla")
-- (Sahiram com o painel INTERNATIONAL: `wibox`, que lhe compunha o corpo; `panel`, que lhe
--  dava a moldura; `Icon`, que lhe punha o relógio ao canto; e a palette `p`, que sómente
--  a esse ícone emprestava a sua tinta. Este manuscripto, ora, nada mais compõe por si —
--  só congrega os organismos que se compõem a si próprios.)

-- ─────────────────────────────────────────────────────────────────────────
-- LEMMA I — Da eleição do écran primário legítimo.
-- Funcção urdida pelo Doutor Braga Us para eleger, dentre os écrans do systema,
-- aquelle que verdadeiramente serve de sede à composição.
--   DOMÍNIO       : nenhum argumento (colhe-se o estado global dos écrans).
--   CONTRA-DOMÍNIO: um écran de geometria não-degenerada (largura e altura > 0).
--   INVARIANTE    : preferir screen.primary; mas se a sua geometria fôr nulla
--                   (v.g. o xrandr deixou por primário um output desligado, de
--                   medida zero), recorra-se ao primeiro écran de área positiva.
--                   Não se achando nenhum, devolve-se o primário tal e qual.
-- Demonstra-se por conseguinte que o valor devolvido é sempre utilizável. Q.E.D.
-- ─────────────────────────────────────────────────────────────────────────
local function resolve_primary()
  local p = screen.primary
  if p and p.geometry and p.geometry.width > 0 and p.geometry.height > 0 then
    return p
  end
  for s in screen do
    if s.geometry and s.geometry.width > 0 and s.geometry.height > 0 then
      return s
    end
  end
  return p
end

-- ─────────────────────────────────────────────────────────────────────────
-- COROLLÁRIO — Da provisão dos leiautes por defeito.
-- Ouvinte (signal) que o Doutor Braga Us ata ao pedido "request::default_layouts":
-- sempre que o systema reclama os arranjos padrão, anexam-se os leiautes que no
-- Livro das Variáveis do Utente (user_vars.layouts) se acham inscriptos.
--   DOMÍNIO : o evento emittido pelo systema de tags.
--   EFFEITO : os leiautes de user_vars.layouts passam a estar disponíveis.
-- ─────────────────────────────────────────────────────────────────────────
tag.connect_signal("request::default_layouts", function()
  awful.layout.append_default_layouts(user_vars.layouts)
end)

-- ─────────────────────────────────────────────────────────────────────────
-- THEÓREMA CENTRAL — Da composição por cada écran.
-- Funcção mestra, da lavra do eminente geómetra Braga Us, applicada a cada
-- écran do systema. A ella se confia dotar todo écran das suas quatro tags e,
-- provando-se ser elle o écran primário, erguer sobre elle a composição
-- integral do violeta-HUD.
--   DOMÍNIO    : s — o écran em processamento.
--   EFFEITO    : sobre s se instituem tags, menus, OSDs, painéis e docas.
--   INVARIANTE : sómente o écran primário (vide LEMMA I) recebe barras,
--                widgets e dashboards; os demais permanecem limpos, com tags só.
-- ─────────────────────────────────────────────────────────────────────────
awful.screen.connect_for_each_screen(

  function(s)
  -- ═════════════════════════════════════════════════════════════════════════════════
  -- THEÓREMA DA GOTEIRA EXTERNA NULLA (Braga Us) — decreto do operador: entre a orla
  -- do ÉCRAN (ou das barras) e a janella NÃO haja folga alguma; folga haja SÓMENTE
  -- entre um programma e outro.
  --
  -- DEMONSTRAÇÃO. Seja g = beautiful.useless_gap. Leia-se awful/layout/init.lua: o
  -- gap applica-se DUAS VEZES, e não uma —
  --   (i)  a área de ladrilhamento nasce de get_bounding_geometry{ margins = g },
  --        donde ella recúa g de cada um dos quatro flancos da workarea;
  --   (ii) e depois, cliente a cliente (linhas 258-266), torna a recuar-se g:
  --        g.x = g.x + g ; g.width = g.width - 2*border - 2*g.
  -- Segue-se que a goteira EXTERNA vale (i)+(ii) = 2g, e a INTERNA, entre dous
  -- vizinhos, vale g+g = 2g também: eis por que TUDO media 6px com g=3, e por que
  -- baixar g não separaria os dous casos — encolheria ambos na mesma razão.
  --
  -- Ora, para annullar SÓ a externa, cancela-se o passo (i) por ENCHIMENTO NEGATIVO
  -- do écran: get_bounding_geometry honra `padding` ANTES de `margins`, e
  -- apply_geometry_adjustments é arithmetica pura — não clampa em zero (verificado no
  -- fonte). Pondo padding = -2g:
  --      passo (i):  W.x - 2g + g = W.x - g
  --      passo (ii): (W.x - g) + g = W.x          -> goteira externa ZERO. Q.E.D.
  -- e a interna conserva-se em 2g, intacta, pois nasce toda do passo (ii).
  --
  -- ADVERTÊNCIA (Braga Us): `s.workarea` passa a reportar a área DILATADA, pois é
  -- ella mesma definida como workarea-menos-padding. Dous consumidores o sentem:
  --   § o cliente MAXIMIZADO, que honraria o padding e transbordaria 2g por sob as
  --     barras — pelo que se poz Theme.maximized_honor_padding = false;
  --   § awful.placement.no_offscreen, que admittirá até 2g fóra do écran para
  --     janellas fluctuantes. Tolera-se: 2g são 6 pixels.
  -- ═════════════════════════════════════════════════════════════════════════════════
  do
    local g = require("beautiful").useless_gap or 0
    s.padding = -2 * g
  end

  -- UMA SÓ ÁREA DE TRABALHO ao arranque (decreto do operador): as demais se accrescentam
  -- á medida da necessidade, pelo botão ADD (+) da concha de governo — vide
  -- src/organisms/tag_controls.lua, que as nomeia "NEW" e as elege incontinenti. As
  -- quatro de outr'ora (VIBE-STUDING, GHOST-SIGN, NEW-ICHIMOKU) sahem d'aqui.
  -- NOTA: mappings/bind_to_tags.lua ata as teclas de 1 a 9; premir Super+i sem que a
  -- etiqueta i exista FORJA uma "NEW" e a elege (emenda do cárcere — dantes era inócuo,
  -- e o operador ficava preso á GLOBAL AGENDA, cuja roda do rato pertence ao baralho).
  -- A PRIMEIRA chama-se GLOBAL AGENDA (decreto do operador): sobre ella — e só
  -- sobre ella — o organismo global_agenda ergue o écran-agenda gamificado
  -- (GIF de fundo, baralho de cartas do segundo cérebro). O nome vem de
  -- user_vars.global_agenda.tag, fonte única partilhada com o organismo.
  -- DUAS ao arranque (decreto novo do operador): a GLOBAL AGENDA — que é
  -- CLAUSTRO SEM JANELLAS (todo cliente que alli aporte é transladado; vide o
  -- CAPÍTULO DA CLAUSURA em global_agenda.lua) — e a DESENVOLVIMENTO, primeira
  -- área de labor real. As seguintes accrescentam-se pelo ADD (+) ou por
  -- Super+número (que forja "NEW" quando a etiqueta pedida não existe).
  awful.tag(
    {
      (user_vars.global_agenda and user_vars.global_agenda.tag) or "GLOBAL AGENDA",
      "DESENVOLVIMENTO",
    },
    s,
    user_vars.layouts[1] -- suit.tile (was [12] = suit.magnifier)
  )
--[[ Máxima moral, colhida pelo Doutor Braga Us: das mais tristes cousas desta vida é chegar-se ao termo e olhar-se para traz com remorso, sabedor de que muito mais se poderia ter obrado e alcançado. --]]
  -- Observe-se: o écran secundário (disposto na vertical) permanece limpo — só tags, sem barras, sem widgets, sem menus, sem OSDs.
  if s == resolve_primary() then
    require("src.organisms.powermenu")(s)
    -- PENDÊNCIA (por resolver): refazer o OSD do calendário; talvez lavrar-se implementação própria.
    -- require("src.organisms.calendar_osd")(s)
    require("src.organisms.volume_osd")(s)
    require("src.organisms.brightness_osd")(s)
    require("src.organisms.titlebar")
    require("src.organisms.volume_controller")(s)

    -- Widgets — os órgãos visíveis que abaixo se instituem sobre o écran primário.
    s.taglist = require("src.organisms.taglist")(s)
    -- A FITA DE PROGRAMMAS: os segmentos powerline dos apps abertos na tag corrente. Toma o
    -- centro da barra superior (opts.center_widget), no logar da antiga fita de estatística.
    s.tasklist = require("src.organisms.tasklist")(s)
    -- ═════════════════════════════════════════════════════════════════════════════════
    -- DA BARRA SUPERIOR e dos DASHBOARDS AO-CLIQUE (vide DESIGN_SYSTEM §5).
    -- Não há colunas estáticas, nem carta monolítica, nem doca: os painéis se manifestam
    -- em popups (por columnas) ao acto de clicar-se nos lozangos do control_center. Assim o
    -- dispôz o Doutor Braga Us, por economia de espaço e por clareza de exposição.
    -- ═════════════════════════════════════════════════════════════════════════════════

    -- ----- BARRA SUPERIOR ----- (a coroa do écran: taglist, controlos de tag, bandeja, teclado, poder)
    -- A antiga radical_bar (ilha-esquerda de segmentos powerline) foi retirada do boot: a barra
    -- unifica-se agora n'UMA só wibar rasa, cuja senhoria compete ao control_center. A tagctl já
    -- inscreve por si o invariante _preserve_colors; o kblayout toma a secção direita (a bandeja
    -- do systema sahiu por decreto do operador — não mais se exhibem apps de segundo plano).
    -- O GUIA DE DISPOSIÇÕES (layoutbox) volta ao serviço, ora ao CANTO SUPERIOR-ESQUERDO,
    -- ANTES das abas de área de trabalho (decreto do operador). Vai por opts.left_lead.
    s.layout_box   = require("src.organisms.layout_list")(s)
    s.tag_controls = require("src.organisms.tag_controls")(s)
    -- LOZANGOS DE TELEMETRIA: a fita CPU·MEM·SSD·HD·GPU·WWW que supersede a MonitorBar do
    -- rodapé. Só rótulos; acendem-se ao attingir-se o limiar de user_vars.telemetry.
    s.monitor_chips = require("src.organisms.monitor_chips")(s)
    s.powerbutton  = require("src.molecules.power")()
    s.kblayout     = require("src.molecules.kblayout")(s)

    -- ----- PAINÉIS (por columnas — residem DENTRO dos dashboards ao-clique) -----
    -- Larguras verba a verba do kit dashboards.jsx (DESIGN_SYSTEM §5), em logar do antigo W=520
    -- uniforme: INFO/USAGE/IP/PROTOCOLS/net-GRAPH/INTERNATIONAL 236; PROCESS/system-GRAPH 264;
    -- CONNECTIONS/APPLICATIONS 300. (CALENDAR 252 já não se instancia — vide infra.)
    local W236 = dpi(mt.panel_w_236)
    local W264 = dpi(mt.panel_w_264)
    local W300 = dpi(mt.panel_w_300)
    s.info_panel         = require("src.organisms.info_panel") { w = W236 }
    s.usage_panel        = require("src.organisms.usage_panel") { w = W236 }
    s.system_graph_panel = require("src.organisms.system_graph_panel") { w = W264 }
    s.process_panel      = require("src.organisms.process_panel") { w = W264 }
    s.net_graph_panel    = require("src.organisms.net_graph_panel") { w = W236 }
    s.ip_panel           = require("src.organisms.ip_panel") { w = W236 }
    s.protocols_donut    = require("src.organisms.protocols_donut") { w = W236 }
    s.connections_panel  = require("src.organisms.connections_panel") { w = W300 }
    s.apps_panel         = require("src.organisms.apps_panel") { w = W300 }
    s.downloads_panel    = require("src.organisms.downloads_panel") { w = W300 }

    -- [DO CALENDÁRIO E DOS RELÓGIOS DO MUNDO. Extincta a pílula da data, e com ella o
    --  dashboard TIME que a mesma abria, cessou de existir sítio onde estes painéis se
    --  pudessem manifestar. Deixam, pois, de se instanciar: a táboa calendárica do mez
    --  (CALENDAR, 252) e o painel INTERNATIONAL com os seus quatro relógios (BRASIL,
    --  FRANÇA, JAPÃO, EUA) — cada qual com o seu despertar próprio. Não é economia de
    --  pixels, senão de memória e de despertares: nenhum d'elles se podia ver. — Braga Us.]

    -- ----- CENTRO DE COMMANDO: a wibar superior (tags | lozangos | relógio) e os dashboards -----
    -- As colunas seguem verba a verba o kit dashboards.jsx (DESIGN_SYSTEM §5), compostas SÓ de
    -- painéis reaes existentes (satellite_panel NÃO se referencia — não há tal painel em Lua).
    require("src.organisms.control_center")(s, {
      left_lead     = s.layout_box,                    -- o guia de leiautes, ANTES das abas
      left_widgets  = { s.taglist, s.tag_controls },   -- secção esquerda da wibar (a tagctl encaixa -22)
      left_chips    = s.monitor_chips,                 -- a fita de telemetria, APÓS a concha
      center_widget = s.tasklist,                      -- CENTRO: a fita de programmas abertos (tasklist)
      right_kb      = s.kblayout,                      -- o arranjo do teclado, antes do poder
      right_widget  = s.powerbutton,                   -- o botão do poder, ao extremo direito
      system_cols  = { { s.info_panel, s.usage_panel }, { s.system_graph_panel, s.process_panel } },
      network_cols = { { s.net_graph_panel, s.ip_panel, s.protocols_donut }, { s.connections_panel, s.apps_panel, s.downloads_panel } },
    })

    -- ----- LANÇADOR: botão GIF circular ao canto inferior-direito e menu de programmas -----
    s.app_launcher = require("src.organisms.app_launcher")(s)

    -- ----- GLOBAL AGENDA: o écran-agenda da PRIMEIRA tag (véu de fundo GIF +
    -- baralho de cartas do segundo cérebro do Notion). O organismo mesmo se ata
    -- ao signal property::selected e só se manifesta na tag homónima; nas
    -- demais áreas de trabalho tudo permanece tal e qual está. -----
    if s.game_mode and s.game_mode.destroy then s.game_mode:destroy() end
    if s.vis_window and s.vis_window.destroy then s.vis_window:destroy() end
    local opcoes_vis = user_vars.vis or {}
    local nome_da_agenda = (user_vars.global_agenda and user_vars.global_agenda.tag)
      or "GLOBAL AGENDA"
    local function tag_da_agenda()
      for _, etiqueta in ipairs(s.tags) do
        if etiqueta.name == nome_da_agenda then return etiqueta end
      end
    end
    local function caixa_da_vis()
      local tela = s.geometry
      local zona = geometria_valhalla.resolver("retrato", tela.width)
      return {
        x = tela.x + zona.x,
        y = tela.y + dpi((user_vars.game_mode or {}).topbar_h or 48) + zona.y,
        width = zona.width,
        height = zona.height,
      }
    end
    s.vis_window = require("src.organisms.vis_window")(s, {
      classes = opcoes_vis.classes,
      cmd = opcoes_vis.cmd,
      marca = opcoes_vis.marca,
      arquivo_log = opcoes_vis.arquivo_log,
      geometry = caixa_da_vis,
      tag = tag_da_agenda,
    })
    if s.global_agenda and s.global_agenda.destroy then s.global_agenda:destroy() end
    s.global_agenda = require("src.organisms.global_agenda")(s)

    -- ----- GAME MODE: a metamorphose da GLOBAL AGENDA em systema pleno (barra
    -- grande ao topo, deck de telemetria grande ao rodapé, écran de carga).
    -- A ORDEM É LOAD-BEARING: conecta property::selected DEPOIS da agenda
    -- (supra), donde o véu mapeia primeiro e as barras pousam por cima. -----
    s.game_mode = require("src.organisms.game_mode")(s, { agenda = s.global_agenda })

    -- (A MONITORBAR do rodapé foi EXTINCTA por decreto do operador: a sua telemetria vive
    --  ora nos lozangos da barra de cima, supra, e o manuscripto retirou-se a src/_attic/.
    --  Com ella se foram quatro line_graph, o relógio de 1s, o pulso REC de 1,4s, os
    --  invólucros de ping e ss, e a reserva de workarea do rodapé.)
  end
end
)

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
