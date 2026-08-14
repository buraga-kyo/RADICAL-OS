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
  mon_h = 19,                           -- rodapé: MESMA altura da barra de cima (era 80)
  mon_h_spec = 80,                      -- a medida do kit, conservada para greppagem
  topbar_h    = 19,                     -- altura da barra de CIMA (metade de 38, a pedido)
  topbar_row_h = 18,                    -- altura ÚTIL do miolo (topbar_h menos o filete de 1px do rodapé)
  topbar_icon = 13,                     -- ícone dos widgets da barra de cima (tag/app/power/kb/leiaute)
  topbar_tray = 14,                     -- base_size dos ícones da systray (+2+2 de margem = 18 = topbar_row_h)
  topbar_tray_pad = 2,                  -- margem em redor da bandeja (era 6: estourava a fita rasa)
  topbar_gap = 6,                        -- intervallo entre peças avulsas da barra (guia de leiautes ↔ abas)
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
  -- Botões de 12 (não 14) n'um miolo de 16: deixam 2px de folga em CIMA e em BAIXO. A 14
  -- encostavam no filete superior da concha (a folga de 1px não se lê como folga).
  tagctl_edge = 1, tagctl_tuck = 10, tagctl_btn_w = 12, tagctl_btn_h = 12,
  tagctl_btn_chamfer = 3, tagctl_btn_icon = 9, haz_w = 7, haz_h = 12, haz_band = 2,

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
