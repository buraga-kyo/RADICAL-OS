-- ══════════════════════════════════════════════════════════════════════════
--   TRACTADO DAS MEDIDAS — src/theme/metrics.lua
-- ══════════════════════════════════════════════════════════════════════════
-- As medidas do leiaute, dadas em números CRÚS, anteriores ao dpi (invoque-se
--   assim: local mt = require("src.theme.metrics")).
--
-- Postulado do dpi:
--   * São números CRÚS. Ao consumidor compete chamar dpi(mt.x) NO PRÓPRIO LOGAR
--     de uso (à imagem do estylo vigente; assim se evita depender de
--     beautiful.xresources antes de beautiful.init).
--   * Os ESTEIOS (struts) NÃO se envolvem em dpi (bar_strut / bar_strut_first).
--     Sobre o ultra-largo DP-0 a 165Hz, envolvê-los em dpi() altera o afastamento
--     da barra — mudança visual que se disfarça em correcção. Permanecem CRÚS,
--     55/100, salvo prova explícita em Xephyr sobre écran real (R10).
--
-- Onde um VALOR REAL AO VIVO se aparta, de propósito, da spec do kit, guardam-se
--   AMBOS (o par spec/real), para que a divergência seja greppável; volver à spec
--   é edição de um só token, como ensinou o insigne Braga Us.
--
-- Nada requer (taboa pura). Os intervallos de sondagem NÃO são tokens de thema —
--   os tunables de comportamento residem em user_vars.performance (uso deste ramo).

return {
  -- Raios, enchimento e borda (spec do kit) -----------------------------
  radius_panel = 4, radius_chip = 3, radius_bar = 2,
  radius_pill  = 5,                     -- de facto (a pílula de 13 cópias); sem equivalente no kit
  pad_panel = 8, pad_header_x = 8, pad_row_y = 3, gap = 8,
  body_top_pad = 6, body_top_pad_spec = 7,   -- de facto 6, ratificado (kit.css diz 7); volver = 1 edição
  border_panel = 1, border_focus = 2,
  corner_tick = 10, tick_stroke = 1.4, divider_h = 2, header_h = 20,

  -- Alturas: a spec do kit ao lado do REAL AO VIVO ratificado (divergência ultra-largo/165Hz, greppável) --
  bar_h = 26,     bar_h_actual = 48,    -- fileira da radical_bar
  bar_popup_h = 56,                     -- barra do painel do control_center
  lozenge_h = 20, lozenge_h_actual = 44,
  -- BARRA RASA (decreto do operador): a barra de cima passa a METADE da altura de
  -- outr'ora (38 -> 19) e o rodapé de telemetria IGUALA-A (80 -> 19), agora que a
  -- fita "REC · LIVE TELEMETRY" foi supprimida. Todo o miolo (tags, concha, ícones,
  -- bandeja, módulos da doca) reescala-se por estes tokens. — Braga Us.
  -- A DOCA DE RODAPÉ FOI EXTINCTA (decreto do operador): a telemetria mudou-se para os
  -- lozangos da barra de cima (src/organisms/monitor_chips.lua) e o monitor_bar retirou-se
  -- ao _attic. Conserva-se o token a ZERO — e não se apaga — pois d'elle derivam ainda as
  -- ancoragens de quem media a sua altura: a collocação dos dashboards e a do lançador
  -- orbital (e a altura da sua barra de busca). A zero, todos assentam no rodapé do écran.
  mon_h = 0,
  mon_h_spec = 80,                      -- a medida do kit, conservada para greppagem
  -- ADVERTÊNCIA DE NOME (Braga Us): a barra MUDOU-SE PARA O RODAPÉ (position="bottom", por
  -- decreto do operador), mas o prefixo `topbar_` conserva-se em todos estes tokens — que
  -- renomeá-los tocaria seis manuscriptos sem alterar um pixel, e o nome já se lê por «a
  -- barra principal». Onde a POSIÇÃO importa (as ancoragens dos popups), o logar de uso o
  -- diz por extenso. O filete de 1px, que era a orla INFERIOR, passou á SUPERIOR: é ella
  -- que ora encara os clientes.
  topbar_h    = 19,                     -- altura da barra principal (metade de 38, a pedido)
  topbar_row_h = 18,                    -- altura ÚTIL do miolo (topbar_h menos o filete de 1px)
  topbar_icon = 13,                     -- ícone dos widgets da barra de cima (tag/app/kb/leiaute)
  -- O PODER pede corpo maior que os demais: é o único glypho de puro contôrno (annel
  -- aberto + haste), sem massa que o sustente ao olho, e foi por isso que o operador o
  -- julgou «muito magro». Quinze é o máximo que a fita de 18px comporta conservando 1,5px
  -- de folga em cada flanco. Anda de par com icons/svg/power_bold.svg. — Braga Us.
  topbar_icon_power = 15,
  topbar_tray = 14,                     -- base_size dos ícones da systray (+2+2 de margem = 18 = topbar_row_h)
  topbar_tray_pad = 2,                  -- margem em redor da bandeja (era 6: estourava a fita rasa)
  -- PENDÃO do arranjo do teclado: 16x11 conserva a razão 3:2 do átomo e deixa 3,5px de
  -- folga na fita de 18. Supersede o glypho de teclado, cujas teclas miúdas se
  -- empastavam n'um borrão a 13px. — Braga Us.
  kb_flag_w = 16, kb_flag_h = 11,
  topbar_gap = 6,                        -- intervallo entre peças avulsas da barra (guia de leiautes ↔ abas)
  -- ENCAIXE dos lozangos de telemetria SOB a concha de governo. Mede-se pelo CHANFRO da
  -- concha (mt.chamfer = 5), que é a sua aresta direita, mais 2px de sobra — de sorte que o
  -- chanfro assente inteiro sobre o enchimento do primeiro lozango e nenhum pixel de fundo
  -- transpareça na costura. É o análogo de tagctl_tuck (que mede pela PONTA da aba, T+2).
  chips_tuck = 7,
  row_h = 18, row_header_h = 16, row_gap = 2, visible_rows = 6,

  -- Listas e rolagem (scroll) -------------------------------------------
  gutter = 10, sb_w = 4, thumb_min_pct = 14, kill_w = 26, kill_icon = 14,   -- kill_w 28->26 (kit .killbtn)

  -- Larguras -------------------------------------------------------------
  panel_w = 520, panel_w_sm = 260, panel_w_md = 300, osd_w = 280, clock_row_w = 504,

  -- ══ POSTULADO DA FOLGA POWERLINE (Braga Us) ══════════════════════════
  -- Seja T o comprimento da PONTA (powerline_tip). Toda fita powerline sobrepõe os
  -- seus segmentos por −T (taglist/tasklist/fita da direita fazem-no por
  -- :set_spacing(-T) ou spacing=-T). D'onde, por construcção, a ponta do vizinho
  -- OCCUPA os primeiros T pixels do segmento seguinte, e o entalhe (socket) come
  -- outros T do próprio. Segue-se o
  --   THEÓREMA DA GUARNIÇÃO MÍNIMA:  pad_flanco  >=  T + G,
  -- onde G é a FOLGA VISÍVEL que se quer entre a diagonal e o primeiro glypho.
  -- Adopta-se G = 8 na barra (que é o valor a que o olho lê "há espaço"), G = 10
  -- onde a ponta é dupla (o primeiro segmento, convexo dos dous lados).
  -- COROLLÁRIO DO ERRO PREGRESSO: ao rebaixar-se a barra, guarnições foram cortadas
  -- ABAIXO de T (tag_pad_l = 10 < T = 12) — donde a ponta da aba anterior invadia o
  -- ícone da seguinte. A altura encolhe; a folga HORIZONTAL, jamais. Q.E.D.
  --
  -- T reduz-se de 12 a 8 porque a ponta é grandeza da MESMA ordem que a altura: uma
  -- ponta de 12 sobre 18px de alto é quasi um triângulo equilátero (deforma a seta).
  seg_pad_x = 10, seg_pad_y = 4, seg_overlap = 18,
  powerline_tip = 8, powerline_tip_lg = 10, chamfer = 5, chamfer_lg = 11,
  chip_px = 104,                        -- ficha militar do powermenu (chip_button)

  -- Esteios (struts): px CRÚS — NÃO envolver em dpi (R10; sob prova de Xephyr) --
  bar_strut = 55, bar_strut_first = 100,

  -- Ícones ---------------------------------------------------------------
  icon_sm = 12, icon_md = 14, icon_lg = 16, icon_row = 18, icon_stat = 30,

  -- Gráphicos -------------------------------------------------------------
  graph_h = 40, graph_samples = 30, mon_samples = 40, net_floor_kbps = 64,

  -- Limiares semânticos (a regra do >=90, quatro vezes; a da temperatura, duas) --
  pct_hot = 90, temp_hot = 80,

  -- ══ ACCRÉSCIMOS DA FIDELIDADE (px CRÚS verbatim do kit; consumam-se via dpi) ══
  -- Os tokens que se seguem transpõem, medida a medida, o kit.css para a lavra do
  --   redesenho pixel-fiel. Os *_actual supra permanecem por ora (os consumidores
  --   ainda os invocam); ao termo da migração, órfãos, serão dados por extirpados.

  -- Etiquetas da barra superior (kit .tags / .tag) ----------------------
  -- Etiquetas: guarnição = T(8) + G(8) em AMBOS os flancos (vide o THEÓREMA supra).
  tag_h = 19, tag_pad_l = 16, tag_pad_r = 16, tag_icon = 11,

  -- Concha dos controles de aba (kit .tagctl / .tagctl__*) — reescalada á barra rasa.
  -- ENCAIXE: tagctl_tuck = T + 2 = 10 é a ÚNICA sobreposição (o intervallo da secção
  -- esquerda passa a 0 em control_center, para que o encaixe não se some a um gap).
  -- Assim a ponta da última aba (T = 8) entra na concha com 2px de sobra, e a
  -- guarnição esquerda (tuck + 10) deixa 10px VISÍVEIS antes da faixa de perigo.
  tagctl_h = 19, tagctl_pad_l = 20, tagctl_pad_r = 10, tagctl_gap = 4,
  -- LEMMA DA CENTRAGEM EXACTA DO BOTÃO (Braga Us). Cravar a altura do botão em número
  -- CRÚ e esperar que ella se centre é fiar-se no resto de uma divisão que o dpi torna
  -- imprevisível: com o factor 1,1375 d'este écran, dpi(12)=13 n'um miolo de dpi(16)=18,
  -- donde 5 pixels de folga que não se partem ao meio — 2 em cima, 3 em baixo — e, sendo
  -- os 2 de cima occupados pelo FILETE de brilho da concha, o botão parecia COLADO ao
  -- alto. Ora não se declara mais a altura: DERIVA-SE ella da folga, em pixels já
  -- convertidos —  btn = inner_px − 2·pad_px  —, donde a centragem é exacta por
  -- construcção, a qualquer dpi. Vide tag_controls.lua. Q.E.D.
  tagctl_edge = 1, tagctl_tuck = 10, tagctl_btn_pad = 3,
  tagctl_btn_chamfer = 3, tagctl_btn_icon = 9,   -- ÓRPHÃO: o íco deriva-se do botão (tag_controls ICON)
  tagctl_filet = 1,                     -- filete de brilho no topo da concha (era 1.5: dominava a folga)
  -- A faixa de perigo: MAIS FINA e de altura PLENA (cola no alto e no baixo do miolo),
  -- a pedido do operador. A altura já não é token — deriva-se do miolo em tag_controls.
  haz_w = 5, haz_band = 2,
  tagctl_btn_w = 12, tagctl_btn_h = 12, -- ÓRPHÃOS (a medida deriva-se); conservam-se por documento

  -- Fita de lozangos (kit .seg / .lozstrip = 24px; NÃO o token stale lozenge_h=20) --
  -- Fita de programmas / lozangos: guarnição = T(8) + G(8); o PRIMEIRO leva G = 10,
  -- pois a sua aresta esquerda é vértice CONVEXO (ponta dupla), não plana.
  seg_h = 24, seg_pad_l = 16, seg_pad_l_first = 18, seg_pad_r = 16, seg_gap = 5,

  -- Dock inferior de telemetria (kit .monitorbar / .monbar__* / .monmod__*) --
  -- (mon_strip_* / mon_haz_* ficaram ÓRPHÃOS: a fita "REC · LIVE TELEMETRY" foi
  --  supprimida por decreto do operador — vide monitor_bar.lua. Conservam-se por
  --  documento da medida do kit.)
  mon_strip_h = 17, mon_strip_pad_x = 13, mon_haz_w = 40, mon_haz_h = 8,
  -- Doca RASA: nenhuma guarnição vertical (a fileira ocupa tudo) e nenhuma lateral
  -- (os chevrons correm de borda a borda). O rail alarga-se, pois agora é UMA linha.
  mon_row_pad_x = 0, mon_row_pad_t = 0, mon_row_pad_b = 0,
  -- mon_overlap === powerline_tip_lg (é o negativo EXACTO da ponta; divergir os dois
  -- descosia a tesselação). Guarnições dos módulos: T_lg(10) + G(8) = 18 (e 12 no
  -- primeiro, cuja aresta esquerda é convexa e não recebe ponta alheia).
  mon_overlap = 10, mon_edge = 1.6, mon_rail_w = 214,
  mon_mod_pad = 18, mon_mod_pad_first = 12, mon_gap = 8,

  -- Menus, lançador, titulares e janelas (kit .ctx / .iconpick / .launcher / .win) --
  ctx_w = 208, ctx_w_sub = 150, ctx_band_h = 26, sig_row_h = 18,
  iconpick_tile = 20, iconpick_pad = 8, iconpick_gap = 4,
  launcher_orbit_r = 168, launcher_app_r = 27, launcher_app_focus_r = 35,
  launcher_edge = 18, win_btn = 9,
  launcher_glow_ext = 150,  -- alcance EXTRA do fulgor laranja além da borda externa dos dentes
  -- Barra de busca do lançador: base COLADA no topo da monitorbar, cauda SOBE e crava no hub.
  -- A ALTURA não é token — deriva-se (centro-do-hub → topo-da-monitorbar), pinando os dois
  -- extremos por construção (vide app_launcher SEARCH_POPUP_H). Largura = search_w_pct% da tela. --
  search_w_pct = 15, search_body_h = 24, search_tail = 64,

  -- Espaçamento de célula das taboas (kit gap:6px) e larguras exactas dos painéis --
  cell_gap = 6,
  panel_w_236 = 236, panel_w_264 = 264, panel_w_300 = 300, panel_w_252 = 252,
}
-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
