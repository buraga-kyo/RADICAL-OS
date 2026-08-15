-- ══════════════════════════════════════════════════════════════════════════
-- src/molecules/line_graph.lua — Da penna do professor BRAGA US.
--
-- TRACTADO SOBRE O ÚNICO RENDERIZADOR DE LINHA/ÁREA (VIOLET HUD §7.4.3 + §7.3.1),
-- demonstrado pelo insigne geómetra Braga Us. Um só renderizador cairo, puro,
-- que serve a AMBOS os graphos do kit:
--   * charts.jsx  LineGraph  — grelha + enchimento de área + halo + traço de 2px
--                              (em três passagens), "poço" (well) reintrante com
--                              borda de accent, escala dynâmica com um `floor`.
--   * monitorbar.jsx MonGraph — `gradient_fill` vertical, mescla additiva
--                               `blend="screen"` ao redor de cada grupo de séries,
--                               escala `fixed100` (0..100 %).
-- Ambos partilham o mesmo cerne de três passagens (área -> halo -> traço) e a
-- polilinha RECTA do kit (segmentos "L"); a flag aditiva smooth=true retoma, quando
-- desejado, o antigo alisamento de Bézier pelo ponto-médio. Por conseguinte, esta
-- obra substitue net_graph_panel.make_graph E monitor_bar.make_area_graph.
--
-- POSTULADO APRESENTATIVO / PURO — nada gera e nada amostra. O DONO empurra os
-- valores (já em %, KB/s, o que seja) por :push(i,v) / :set_data(i,vals); cada
-- valor é ainda assim guardado por tonumber() aqui, por defesa (nil -> 0, concorde
-- às duas implementações vivas). Ambos os mutadores emittem "widget::redraw_needed".
-- Retorna um widget-base com aquelles métodos + referências de clausura directas
-- aos seus vectores de séries (jamais consulta ids — LEMMA R1).
--
-- DA ESCALA (não normalizada a 0..1 — assim como no código vivo que substitue):
--   fixed100=true  -> peak = 100 (as séries são percentagens).
--   fixed100=false -> peak = max(floor, max(valores)) (dynâmica; o `floor` guarda o ruído baixo).
--
-- As côres são SEMPRE tokens da palette (series[i].color, p.grid, p.inset). Os
-- multiplicadores de alpha/largura abaixo são parâmetros intrínsecos do traçado
-- de graphos (não há token de DS para elles; o crivo de aceitação por pixel-diff
-- exclue as regiões de grapho).
--
-- Uso:
--   local line_graph = require("src.molecules.line_graph")
--   -- estylo net_graph (escala dynâmica, poço, grelha, halo):
--   local g = line_graph{ series = {{ color = p.data4, data = zeros(30) }}, floor = 64 }
--   g:push(1, kbps)
--   -- estylo monitor_bar (preenche a caixa, área em gradiente, mescla screen, %):
--   local mg = line_graph{ series = {{color=p.data1},{color=p.data4}},
--                          fill = true, gradient_fill = true, blend = "screen",
--                          fixed100 = true, grid = false, halo = false, well = false }
-- ══════════════════════════════════════════════════════════════════════════

local gears = require("gears")
local wibox = require("wibox")
local dpi   = require("beautiful.xresources").apply_dpi
local p     = require("src.theme.palette")
local mt    = require("src.theme.metrics")

-- Operadores cairo para a mescla additiva "screen" (MonGraph). lgi é o mesmo
-- substrato de renderização de baixo nível sobre o qual assentam gears/wibox;
-- guardado, de sorte que a mescla se torne funcção nulla, com graça, se ausente.
local OP_SCREEN, OP_OVER, CAIRO_MATRIX, GLIB, CAIRO
do
  local ok, lgi = pcall(require, "lgi")
  if ok and lgi and lgi.cairo then
    if lgi.cairo.Operator then
      OP_SCREEN = lgi.cairo.Operator.SCREEN
      OP_OVER   = lgi.cairo.Operator.OVER
    end
    CAIRO_MATRIX = lgi.cairo.Matrix   -- serve á ancoragem exacta do degradê (vide gradient_for)
    GLIB  = lgi.GLib                  -- relógio monotónico do alisamento do pico (modo scroll)
    CAIRO = lgi.cairo                 -- superfícies do cache-blit do modo scroll (vide w:draw)
  end
end

-- Matriz ÚNICA do módulo, reiniciada in loco a cada uso (m:init) — set_matrix COPIA
-- o valor para dentro do pattern, donde a partilha é legítima e mata a allocação de
-- um GObject lgi por série por desenho que aqui se lavrava. — Braga Us.
local M_SHARED = CAIRO_MATRIX and CAIRO_MATRIX()

-- Geometria/alpha intrínsecos do grapho (NÃO tokens do design-system — vide o cabeçalho). --
local PAD    = 4    -- reintrância do plot quando `well` (o pad do LineGraph do kit); dpi() no ponto de uso
local WELL_R = 4    -- raio do canto do poço (kit LineGraph borderRadius:4)
local HALO_W = 5    -- largura do traço translúcido do halo (kit strokeWidth:5)
local MAIN_W = 2    -- largura do traço da linha principal
local MAIN_A = 1.0  -- alpha da linha principal (kit: opacidade plena)
-- alpha da grelha horizontal (kit: 0.22 / 0.12 / 0.22 nas 3 linhas de 25/50/75%)
local GRID_A_STRONG, GRID_A_FAINT = 0.22, 0.12
-- alpha (fixa) da grelha vertical, traçada sobre p.v400 (kit: opacity 0.06)
local VGRID_A = 0.06
-- fracções das 3 linhas de grelha (horizontaes E verticaes), a 25/50/75% (kit)
local GRID_FRACS = { 0.25, 0.5, 0.75 }
-- paradas verticaes do gradient_fill (MonGraph): opaco JUNTO Á LINHA -> meio -> footer
-- quasi-diáphano. O degradê ancora-se ao traço (vide w:draw), não ao topo do plot.
local GRAD_TOP, GRAD_MID, GRAD_BOT, GRAD_MID_STOP = 0.6, 0.16, 0.02, 0.62

-- côres da palette decompostas uma só vez (tokens estáticos)
local GRID_R, GRID_G, GRID_B    = p.rgb(p.grid)
local INSET_R, INSET_G, INSET_B = p.rgb(p.inset)
local V400_R, V400_G, V400_B    = p.rgb(p.v400)

-- ── DA ECONOMIA DE ALLOCAÇÕES no caminho de desenho — Braga Us ────────────
-- LEMMA DO LIXO: o :draw corre a 1 Hz para CINCO séries; se cada passagem
-- engendrar a taboa `pts` e mais uma sub-taboa {x=,y=} por amostra (40, vide
-- mt.mon_samples), lavram-se ~205 taboas por segundo — perto de 70 MB/hora de
-- lixo que o colector há-de varrer, e o heap Lua incha de 17 a 41 MiB em cinco
-- minutos (medido). Remédio: DOUS vectores planos de escalares, alheios ao
-- widget e reaproveitados, sobrescriptos in loco. Legítimo porque o desenho é
-- synchrono e de uma só linha de execução: nenhuma série lê o vector de outra,
-- e cada série o reescreve por inteiro antes de o consumir. Q.E.D.
local PX, PY = {}, {}

-- Funcção trace_segments — IÇADA para o escopo do módulo (era clausura nascida
-- a cada draw). Emitte SÓ os segmentos da polilinha (de i=2 em diante), SEM o
-- move_to inicial: o chamador é quem posiciona a pena no ponto de partida. Assim
-- a MESMA rotina serve, sem quebrar o subpath, tanto ao enchimento (que parte da
-- baseline e há-de fechar por ella) quanto aos traços (halo/linha, que partem do
-- 1º ponto). Por defeito RECTA (segmentos "L", tal como o kit LineGraph/MonGraph);
-- sob smooth=true retoma o alisamento de Bézier pelo ponto-médio (controlos no
-- meio-caminho horizontal entre vizinhos).
-- NOTA CAUTELAR: um cr:move_to aqui dentro iniciaria um NOVO sub-path e faria o
-- enchimento fechar-se por uma DIAGONAL (canto inf-direito -> 1º ponto), donde a
-- área degenerava em cunha. Por isso o move_to vive SÓ no chamador. — Braga Us.
local function trace_segments(cr, count, smooth)
  for i = 2, count do
    if smooth then
      local px, py = PX[i - 1], PY[i - 1]
      local cx, cy = PX[i], PY[i]
      local mx = (px + cx) / 2
      cr:curve_to(mx, py, mx, cy, cx, cy)
    else
      cr:line_to(PX[i], PY[i])
    end
  end
end

-- ── LEMMA DO DEGRADÊ ANCORADO POR MATRIZ (Braga Us) ───────────────────────
-- gears.color memoiza descriptores em CADEIA, jamais em TÁBOA; ora o degradê do
-- gradient_fill é táboa, e refazia-se a cada série e a cada draw — cinco patterns
-- cairo por segundo (GObject + involucro lgi + táboa de paradas), em fila perpétua
-- de finalização. Memoizá-lo pela geometria (topo, base) esbarra em que o topo
-- desliza de contínuo com os dados: a cache degeneraria, ou pagar-se-ia a quantização
-- em erro visível.
-- ARTIFÍCIO: constrúa-se o degradê UMA vez por côr, em espaço UNITÁRIO (de y=0 a
-- y=1), e ancore-se-o á geometria do momento pela MATRIZ do próprio pattern, que
-- leva o espaço do utente ao espaço do padrão: y' = (y - topo) / (base - topo).
-- Donde xx=1, yy=1/h, y0=-topo/h. O resultado é EXACTAMENTE o de outr'ora — prova-se
-- por differença de pixels, que dá zero — e allocação nenhuma por desenho. Q.E.D.
-- Legítimo mutar a matriz de um pattern partilhado: o desenho é synchrono, e a
-- matriz se impõe immediatamente antes de cada uso. Faltando lgi.cairo.Matrix,
-- recahe-se com graça no antigo caminho, que engendra o pattern á geometria.
local grad_memo = {}
local function gradient_unit(color)
  local pat = grad_memo[color]
  if not pat then
    pat = gears.color({
      type = "linear",
      from = { 0, 0 },
      to   = { 0, 1 },
      stops = {
        { 0,             p.a(color, GRAD_TOP) },
        { GRAD_MID_STOP, p.a(color, GRAD_MID) },
        { 1,             p.a(color, GRAD_BOT) },
      },
    })
    grad_memo[color] = pat
  end
  return pat
end

local function gradient_for(color, top_y, bot_y)
  local h = bot_y - top_y
  if not CAIRO_MATRIX or h <= 0 then
    -- caminho de recurso: sem matriz (ou com altura degenerada), faz-se como d'antes
    return gears.color({
      type = "linear",
      from = { 0, top_y },
      to   = { 0, bot_y },
      stops = {
        { 0,             p.a(color, GRAD_TOP) },
        { GRAD_MID_STOP, p.a(color, GRAD_MID) },
        { 1,             p.a(color, GRAD_BOT) },
      },
    })
  end
  local pat = gradient_unit(color)
  M_SHARED:init(1, 0, 0, 1 / h, 0, -top_y / h)
  pat:set_matrix(M_SHARED)
  return pat
end

-- ──────────────────────────────────────────────────────────────────────────
-- Funcção line_graph — concebida pelo Doutor Braga Us como renderizador único.
--   DOMÍNIO (`args`, taboa facultativa): grid, halo, well, gradient_fill, blend,
--     fixed100, floor, fill, width, height e series ({{color, data}, ...}).
--   CONTRA-DOMÍNIO: retorna o widget-base `w`, dotado de :fit, :draw, :push e
--     :set_data. INVARIANTE: cada valor de série é guardado por tonumber (nil -> 0).
local function line_graph(args)
  args = args or {}

  local grid          = args.grid ~= false
  local halo          = args.halo ~= false
  local well          = args.well ~= false
  local gradient_fill = args.gradient_fill and true or false
  local blend         = args.blend
  local fixed100      = args.fixed100 and true or false
  local floor         = args.floor or mt.net_floor_kbps
  local fill          = args.fill and true or false
  -- Alisamento: por defeito RECTO (segmentos "L", como o kit LineGraph/MonGraph);
  -- smooth=true reactiva o antigo alisamento de Bézier pelo ponto-médio (aditivo).
  local smooth        = args.smooth and true or false
  -- ── MODO SCROLL (game mode) — a rolagem contínua "como água" ─────────────
  -- scroll=true muda a cinemática: o dono semeia SAMPLES+1 pontos (o +1 é a
  -- amostra ENTRANTE, fóra da borda direita) e rege a fase por :set_phase(f),
  -- f em [0,1] = fracção decorrida do intervalo de amostragem. Cada ponto k
  -- assenta em x + (k-1-f)*step com step = pw/(count-2): a f=0 o penúltimo
  -- ponto toca a borda direita e o último jaz fóra (clipado); a f->1 o
  -- primeiro sae pela esquerda e o último alcança a borda. PROVA DA COSTURA:
  -- a f=1 o ponto k está em x+(k-2)*step; pousada a amostra nova elle vira o
  -- lógico k-1 e f volta a 0 — x+((k-1)-1)*step: o MESMO pixel. Nenhum degrau,
  -- ainda que o sampler chegue com jitter (a fase ancora no pouso). Q.E.D.
  -- Tudo do scroll (clip, grelha rolante, pico alisado) é GATED por esta flag:
  -- o caminho legado permanece bit-idêntico. — Braga Us.
  local scroll        = args.scroll and true or false

  -- dimensionamento do fit: largura do chamador ou disponível; altura = explícita
  -- / graph_h / (fill -> disponível)
  local fw = args.width
  local fh = args.height
  if fh == nil and not fill then fh = dpi(mt.graph_h) end

  -- Séries: {{ color, data = {..} }, ...}. data facultativa (o dono semeia/empurra).
  -- ANEL DE AMOSTRAS: cada série guarda { data, head, n } — head aponta ao MAIS
  -- VELHO; o lógico k (1=velho .. n=novo) mora em data[head+k-1] com wrap. O push
  -- SOBRESCREVE o mais velho in loco: O(1), em logar do antigo table.remove(d,1)
  -- que memmove-ava o vector inteiro a cada amostra. A ordem física é irrelevante
  -- ao pico (máximo é comutativo); só o desenho percorre em ordem lógica.
  -- A tinta decompõe-se UMA vez aqui (s.r/s.g/s.b): p.rgb engendra 4 cadeias por
  -- chamada e corria por série POR DESENHO. — Braga Us.
  local series = {}
  for i, sdef in ipairs(args.series or {}) do
    local d = {}
    if type(sdef.data) == "table" then
      for k = 1, #sdef.data do d[k] = tonumber(sdef.data[k]) or 0 end
    end
    local color = sdef.color or p.v500
    local sr, sg, sb = p.rgb(color)
    series[i] = { color = color, data = d, head = 1, n = #d, r = sr, g = sg, b = sb }
  end

  -- Odómetro de pushes da série 1: a grelha vertical rolante mede por elle a
  -- distância TOTAL percorrida (offset por fase sózinha ressaltaria a cada pouso).
  local push_count = 0

  -- ── CACHE-BLIT do modo scroll (LEMMA DA TELA GRAVADA — Braga Us) ─────────
  -- MEDIU-SE (harness headless, i5-10400F): redesenhar as passagens a cada
  -- quadro custa ~3,3 ms por série (e 16,5 ms com blend "screen", que o pixman
  -- compõe sem fast-path) — quatro graphos a 60 qps saturariam o fio único do
  -- WM. REMÉDIO: grava-se o traçado UMA vez por amostra (e por mudança de
  -- pico >1%) numa superfície recatada, e cada quadro apenas BLITA a gravura
  -- deslocada de -f*step pela matriz do pattern (filtro bilinear: o passo
  -- sub-pixel sae líquido). O blend "screen" fica de graça: paga-se no
  -- gravar (1x/s), não no blitar (60x/s). A superfície leva margem de
  -- HALO_W+1 por flanco e a largura estendida de +step (o ponto entrante).
  -- `stamp` invalida no pouso (push/set_data); o pico alisado invalida ao
  -- mover-se mais de 1%. Sem lgi, recahe-se no redesenho directo por fase.
  local cache = { surf = nil, pat = nil, w = 0, h = 0, stamp = -1, peak = 0 }
  local stamp = 0

  local w = wibox.widget.base.make_widget()
  w._phase = 0

  -- Método w:fit — de Braga Us. DOMÍNIO: (_, avail_w, avail_h). CONTRA-DOMÍNIO:
  --   (rw, rh) — a largura pedida (fw ou disponível) e a altura (disponível se
  --   fill, senão fh ou disponível).
  function w:fit(_, avail_w, avail_h)
    local rw = fw or avail_w
    local rh = fill and avail_h or (fh or avail_h)
    return rw, rh
  end

  -- Funcção paint_series — o miolo das TRÊS PASSAGENS (área -> halo -> traço),
  -- extrahido do draw para servir a TRÊS senhores: o caminho legado (phase=0,
  -- geometria count-1), a gravura do cache (phase=0, geometria count-2, sobre a
  -- superfície recatada) e o recurso directo sem lgi (phase=f). DOMÍNIO:
  -- (cr, ox, oy, pw, ph, phase, dyn_peak). A arithmética é a MESMA de outr'ora:
  -- ponto k em ox+(k-1-phase)*step — com phase=0 e legado, ox+(k-1)*step,
  -- bit-idêntico ao manuscripto anterior (provado por differença de pixels).
  local function paint_series(cr, ox, oy, pw, ph, phase, dyn_peak)
    local min_count = scroll and 3 or 2
    for si = 1, #series do
      local s     = series[si]
      local vals  = s.data
      local count = s.n
      if count >= min_count then
        local sr, sg, sb = s.r, s.g, s.b

        -- escala: 100 (percentagens) sob fixed100; senão o pico PARTILHADO do chamador.
        local peak = fixed100 and 100 or dyn_peak
        if peak <= 0 then peak = 1 end

        -- Os pontos assentam nos vectores planos PX/PY do módulo (vide o LEMMA DO
        -- LIXO no cabeçalho): sobrescriptos in loco, zero taboas por passagem.
        -- Percorre-se o anel em ordem LÓGICA (head = mais velho); no modo scroll o
        -- denominador é count-2 (o último ponto vive fóra da borda) e a fase
        -- desloca tudo à esquerda — vide a PROVA DA COSTURA no cabeçalho da flag.
        local head = s.head
        local step = pw / math.max(count - (scroll and 2 or 1), 1)
        for i = 1, count do
          local idx = head + i - 1
          if idx > count then idx = idx - count end
          local frac = vals[idx] / peak
          if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
          PX[i] = ox + (i - 1 - phase) * step
          PY[i] = oy + ph - (ph * frac)
        end

        if blend == "screen" and OP_SCREEN then cr:set_operator(OP_SCREEN) end

        -- passagem 1: enchimento de área (plano, ou gradiente vertical para o MonGraph).
        -- UM só sub-path, fechado pela BASELINE (concorde a charts.jsx areaPath /
        -- monitorbar.jsx area): baseline-esq -> 1º ponto -> polilinha -> baseline-dir ->
        -- close_path (volta pela baseline). É a área SOB a curva, não a cunha diagonal.
        cr:new_path()
        cr:move_to(PX[1], oy + ph)             -- canto inferior-esquerdo (na baseline)
        cr:line_to(PX[1], PY[1])               -- sobe ao 1º ponto de dado
        trace_segments(cr, count, smooth)      -- CONTINUA o mesmo sub-path (sem move_to)
        cr:line_to(PX[count], oy + ph)         -- desce ao canto inferior-direito (na baseline)
        cr:close_path()                        -- fecha PELA baseline, e não por diagonal
        if gradient_fill then
          -- O degradê ancora-se á LINHA (o ponto mais alto da série = menor y), e não ao
          -- topo do plot: assim o laranja opaco nasce JUNTO ao traço e esmaece a diáphano
          -- ao chegar ao footer — de sorte que TODA série (inda a de valor baixo, v.g.
          -- CPU 6% ou GPU 8%) exiba o mesmo enchimento, e não só a de pico (NET). Sem
          -- isto, as séries baixas cahíam na zona inferior quasi-transparente do degradê
          -- (alpha 0.02) e semelhavam "só linha, sem enchimento". — Braga Us.
          -- (o pattern vem memoizado POR CÔR e ancorado por matriz — vide gradient_for)
          local top_y = PY[1]
          for i = 2, count do if PY[i] < top_y then top_y = PY[i] end end
          cr:set_source(gradient_for(s.color, top_y, oy + ph))
          cr:fill()
        else
          cr:set_source_rgba(sr, sg, sb, p.alpha.graph_area)
          cr:fill()
        end

        -- passagem 2: halo (traço grosso e translúcido, por baixo da linha)
        if halo then
          cr:new_path(); cr:move_to(PX[1], PY[1]); trace_segments(cr, count, smooth)
          cr:set_source_rgba(sr, sg, sb, p.alpha.graph_halo)
          cr:set_line_width(dpi(HALO_W))
          cr:stroke()
        end

        -- passagem 3: a linha principal
        cr:new_path(); cr:move_to(PX[1], PY[1]); trace_segments(cr, count, smooth)
        cr:set_source_rgba(sr, sg, sb, MAIN_A)
        cr:set_line_width(dpi(MAIN_W))
        cr:stroke()

        if blend == "screen" and OP_OVER then cr:set_operator(OP_OVER) end
      end
    end
  end

  -- Método w:draw — o pincel geométrico de Braga Us. DOMÍNIO: (_, cr, width,
  --   height). EFEITO: traça, sobre o contexto cairo, o poço (opcional), a grelha
  --   (opcional) e cada série em três passagens (área -> halo -> traço), com a
  --   polilinha recta do kit (ou de Bézier, sob smooth=true). No modo scroll,
  --   blita a gravura do cache deslocada pela fase (vide o LEMMA DA TELA
  --   GRAVADA, supra). Nada retorna.
  function w:draw(_, cr, width, height)
    local pad = dpi(PAD)
    local x, y, pw, ph
    if well then
      x, y = pad, pad
      pw = math.max(1, width - pad * 2)
      ph = math.max(1, height - pad * 2)
      -- poço reintrante: SÓ bg p.inset, raio 4, SEM borda de accent (kit LineGraph)
      gears.shape.rounded_rect(cr, width, height, dpi(WELL_R))
      cr:set_source_rgba(INSET_R, INSET_G, INSET_B, p.alpha.well)
      cr:fill()
    else
      x  = 0
      pw = math.max(1, width)
      y  = dpi(2)
      ph = math.max(1, height - dpi(4))
    end

    local f = scroll and self._phase or 0
    local use_cache = scroll and CAIRO ~= nil
    local cap = series[1] and series[1].n or 0
    -- deposita os degraus da quantização do set_phase (4 por pixel de passo)
    if scroll and cap >= 3 then
      self._phase_steps = math.max(24, math.ceil(4 * (pw / (cap - 2))))
    end

    -- grelha (kit LineGraph): 3 horizontaes em 25/50/75% sobre p.grid (alpha
    -- 0.22/0.12/0.22) + 3 verticaes nas mesmas fracções sobre p.v400 @0.06.
    if grid then
      cr:set_line_width(dpi(1))
      -- horizontaes: alpha alterna forte/tênue/forte (índice 0/1/2 => 0.22/0.12/0.22);
      -- PINADAS sempre — a régua vertical (y) não rola com os dados.
      for i = 1, 3 do
        local gy = y + ph * GRID_FRACS[i]
        cr:set_source_rgba(GRID_R, GRID_G, GRID_B, ((i - 1) % 2 == 0) and GRID_A_STRONG or GRID_A_FAINT)
        cr:move_to(x, gy); cr:line_to(x + pw, gy); cr:stroke()
      end
      -- verticaes: mesma alpha ténue (0.06), sobre p.v400. No modo scroll ellas
      -- VIAJAM com os dados: sob cache, gravam-se NA gravura (o blit as desloca
      -- junto — vide infra); sem cache (recurso directo), traçam-se aqui pelo
      -- odómetro + fase; no legado, pinadas nas fracções, como sempre.
      if not use_cache then
        cr:set_source_rgba(V400_R, V400_G, V400_B, VGRID_A)
        if scroll and cap >= 3 then
          local gstep  = pw / (cap - 2)
          local offset = ((push_count + f) * gstep) % pw
          for i = 1, 3 do
            local gx = x + ((pw * GRID_FRACS[i] - offset) % pw)
            cr:move_to(gx, y); cr:line_to(gx, y + ph); cr:stroke()
          end
        else
          for i = 1, 3 do
            local gx = x + pw * GRID_FRACS[i]
            cr:move_to(gx, y); cr:line_to(gx, y + ph); cr:stroke()
          end
        end
      end
    end

    -- PICO PARTILHADO (só escala dynâmica, fixed100=false): TODAS as séries medem-se pela
    -- MESMA régua vertical. Sem isto, o par download/upload do NET escalaria cada qual ao
    -- próprio máximo, e o upload (tipicamente << download) encheria a própria altura,
    -- mentindo a magnitude. Com fixed100=true o pico é 100 (percentagens), e isto dispensa-se.
    -- Para uma série única (v.g. net_graph_panel), o pico partilhado iguala o da série — nada muda.
    local shared_peak
    if not fixed100 then
      shared_peak = floor
      -- percorre-se o anel em ordem PHYSICA (o máximo é commutativo); os valores
      -- já foram coagidos a número no pouso — nada de tonumber por desenho.
      for k = 1, #series do
        local sk = series[k]
        local dk = sk.data
        for j = 1, sk.n do
          local n = dk[j]
          if n > shared_peak then shared_peak = n end
        end
      end
      if shared_peak <= 0 then shared_peak = 1 end
      -- ── PICO ALISADO (só scroll): a régua salta PARA CIMA no instante (jamais
      -- se clipa a linha) e DESCE por approximação exponencial (idioma da casa,
      -- 1-exp(-k*dt)), senão a sahida do máximo da janela fazia toda série
      -- ressaltar verticalmente num só quadro. dt pelo relógio monotónico.
      if scroll and GLIB then
        local now = GLIB.get_monotonic_time()
        local dt  = math.min(0.5, (now - (self._peak_t or now)) / 1e6)
        self._peak_t = now
        local sm = self._peak_s
        if not sm or shared_peak > sm then
          self._peak_s = shared_peak
        else
          self._peak_s = sm + (shared_peak - sm) * (1 - math.exp(-1.2 * dt))
        end
        shared_peak = self._peak_s
      end
    end

    -- CLIP DO PLOT (só scroll): a f>0 o primeiro ponto jaz fóra da borda esquerda
    -- e o último fóra da direita; sem clip, elles (e o halo de 5px) sangrariam
    -- sobre os vizinhos. Folga vertical de HALO_W para conservar a suavidade do
    -- halo a 0% e a 100%. O caminho legado não clipa — bit-idêntico. — Braga Us.
    if scroll then
      cr:save()
      cr:rectangle(x, y - dpi(HALO_W), pw, ph + 2 * dpi(HALO_W))
      cr:clip()
    end

    if use_cache then
      -- ── TELA GRAVADA: (re)grava-se só ao pouso de amostra, á mudança de pico
      -- (>1%) ou de tamanho; cada quadro é UM blit deslocado. ──
      local mg    = dpi(HALO_W) + 1                       -- margem da gravura (halo + AA)
      local gstep = (cap >= 3) and pw / (cap - 2) or 0
      local cw    = math.ceil(pw + gstep + 2 * mg)
      local chh   = math.ceil(ph + 2 * mg)
      local dyn_peak = shared_peak or 0
      local resize   = (cache.w ~= cw or cache.h ~= chh or not cache.surf)
      local peak_mov = (not fixed100) and cache.peak > 0
                       and math.abs(dyn_peak - cache.peak) > cache.peak * 0.01
      if resize or cache.stamp ~= stamp or peak_mov then
        if resize then
          cache.surf = CAIRO.ImageSurface(CAIRO.Format.ARGB32, cw, chh)
          cache.pat  = CAIRO.Pattern.create_for_surface(cache.surf)
          cache.w, cache.h = cw, chh
        end
        local cr2 = CAIRO.Context(cache.surf)
        if not resize then
          cr2:set_operator(CAIRO.Operator.CLEAR); cr2:paint()
          cr2:set_operator(CAIRO.Operator.OVER)
        end
        -- grelha vertical rolante GRAVADA a fase 0 (o blit lhe empresta a fase).
        -- Cada linha ganha uma CÓPIA a +pw: é ella que entra pela faixa direita
        -- estendida quando a original desliza para fóra — sem isso a linha que
        -- embrulha a meio do intervalo só renasceria no pouso seguinte.
        if grid and cap >= 3 then
          cr2:set_line_width(dpi(1))
          cr2:set_source_rgba(V400_R, V400_G, V400_B, VGRID_A)
          local offset0 = (push_count * gstep) % pw
          for i = 1, 3 do
            local gx = mg + ((pw * GRID_FRACS[i] - offset0) % pw)
            cr2:move_to(gx, mg); cr2:line_to(gx, mg + ph); cr2:stroke()
            cr2:move_to(gx + pw, mg); cr2:line_to(gx + pw, mg + ph); cr2:stroke()
          end
        end
        paint_series(cr2, mg, mg, pw, ph, 0, dyn_peak)
        cache.stamp, cache.peak = stamp, dyn_peak
      end
      -- o blit: a matriz do pattern leva o espaço do utente ao da gravura —
      -- pattern(0,0) pousa em (x - mg - f*gstep, y - mg). Filtro bilinear
      -- (defeito GOOD) verte o passo sub-pixel em movimento líquido.
      M_SHARED:init(1, 0, 0, 1, -(x - mg - f * gstep), -(y - mg))
      cache.pat:set_matrix(M_SHARED)
      cr:set_source(cache.pat)
      cr:paint()
    else
      -- caminho directo: o legado (phase 0, como sempre foi) e o recurso do
      -- scroll sem lgi (redesenho por fase — mais caro, porém correcto).
      paint_series(cr, x, y, pw, ph, f, shared_peak or 0)
    end

    if scroll then cr:restore() end -- desfaz o clip do plot (e o line_width vazado)
  end

  -- Método w:push — de Braga Us. DOMÍNIO: (i, v) — índice da série e o novo valor.
  --   EFEITO: sobrescreve EM ANEL o mais antigo (O(1), vide o cabeçalho das séries);
  --   o dono semeia a profundidade desejada; nil coage-se a 0 (concorde ao push
  --   vivo). No modo scroll, ZERA a fase (a amostra pousou — a janela recomeça a
  --   deslizar do mesmo pixel, vide a PROVA DA COSTURA). Emitte um redesenho.
  function w:push(i, v)
    local s = series[i]
    if not s then return end
    local num = tonumber(v) or 0
    if s.n == 0 then
      s.data[1] = num
      s.head, s.n = 1, 1
    else
      s.data[s.head] = num          -- o slot do mais velho recebe o mais novo
      s.head = (s.head % s.n) + 1   -- e o vizinho vira o novo mais velho
    end
    if i == 1 then push_count = push_count + 1 end
    stamp = stamp + 1               -- invalida a gravura do cache-blit
    if scroll then self._phase = 0 end
    self:emit_signal("widget::redraw_needed")
  end

  -- Método w:set_data — de Braga Us. DOMÍNIO: (i, vals) — índice da série e o novo
  --   histórico. EFEITO: substitue a história da série i (cada valor guardado por
  --   tonumber; anel re-semeado com head=1). Emitte um redesenho.
  function w:set_data(i, vals)
    local s = series[i]
    if not s then return end
    local d = {}
    if type(vals) == "table" then
      for k = 1, #vals do d[k] = tonumber(vals[k]) or 0 end
    end
    s.data, s.head, s.n = d, 1, #d
    stamp = stamp + 1               -- invalida a gravura do cache-blit
    self:emit_signal("widget::redraw_needed")
  end

  -- Método w:set_phase — de Braga Us (SÓ modo scroll; no-op silencioso no legado).
  --   DOMÍNIO: f em [0,1], fracção decorrida do intervalo de amostragem (o dono a
  --   computa pelo relógio monotónico ancorado no POUSO da amostra). EFEITO: desloca
  --   a janela e pede redesenho — os graphos irmãos no MESMO wibox coalescem num só
  --   repaint. QUANTIZAÇÃO AO QUARTO DE PIXEL: o laço do dono bate á taxa do
  --   monitor (165), mas o passo do scroll é sub-pixel (~0,04px/quadro) — repintar
  --   quadros cujo deslocamento visível não mudou 0,25px é dissipação pura. O draw
  --   deposita em _phase_steps quantos degraus de 1/4px cabem no intervalo
  --   (4*step, piso 24); f quantiza-se a esses degraus e os iguais absorvem-se
  --   sem custo — o bilinear do blit verte os 0,25px em movimento liso. Q.E.D.
  function w:set_phase(f2)
    if not scroll then return end
    if f2 < 0 then f2 = 0 elseif f2 > 1 then f2 = 1 end
    local steps = self._phase_steps
    if steps then f2 = math.floor(f2 * steps) / steps end
    if f2 == self._phase then return end
    self._phase = f2
    self:emit_signal("widget::redraw_needed")
  end

  return w
end

return line_graph

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
