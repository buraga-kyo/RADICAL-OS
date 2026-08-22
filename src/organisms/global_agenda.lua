-- ══════════════════════════════════════════════════════════════════════════
--   TRACTADO DA GLOBAL AGENDA — src/organisms/global_agenda.lua
-- ══════════════════════════════════════════════════════════════════════════
-- Seja dada a PRIMEIRA área de trabalho, baptizada GLOBAL AGENDA. Sobre ella —
-- e SÓMENTE sobre ella — ergue-se um écran-agenda gamificado, espelho do
-- segundo cérebro do operador no Notion (a página «👽 Eu»):
--
--   ┌─────────────────────────────────────────────────────────────┐
--   │ GLOBAL AGENDA                            (papel de parede    │
--   │  ▔▔▔▔▔▔▔▔▔▔▔▔                             = GIF cyberpunk    │
--   │            ┌───────────────┐  ← carta passada  animado)     ○│ ← trilho
--   │            │  esmaecida    │     (sobe, encolhe, esvae)     ◆│   de pontos
--   │        ┌───┴───────────────┴───┐                            ○│   (salto ao
--   │        │   CARTA EM FOCO       │  ← plena, ao centro        ○│    clique)
--   │        │   (PLAYER, MISSÕES…)  │                            ○│
--   │        └───┬───────────────┬───┘                             │
--   │            │   próxima     │  ← espreita de baixo,          │
--   │            └───────────────┘     menor e mais funda          │
--   │                  SCROLL ▼                                    │
--   └─────────────────────────────────────────────────────────────┘
--
-- A RODA DO RATO governa o baralho (deck): cada giro faz a carta seguinte
-- SUBIR do rodapé ao centro, emquanto a que lá estava se recolhe ao alto,
-- mais pequena e mais tênue — tal e qual o esboço do operador. O clique n'uma
-- carta não-focada trá-la ao foco; o botão do MEIO devolve o baralho ao início.
--
-- AS CARTAS (dados do instantâneo src/assets/global_agenda_data.lua):
--   HOJE · PLAYER (nível, XP, habilidades, títulos) · MISSÕES (a rotina, com
--   XP por missão) · ALARMES (as horas da rotina armadas) · HÁBITOS (a semana
--   em pips) · ÁREAS DA VIDA (chips que abrem o Notion) · LOJA (moedas ⬡
--   ganhas por XP resgatam as recompensas da Loja do Notion).
--
-- POSTULADOS DE ECONOMIA (Braga Us):
--   § o organismo NADA pinta nem sonda quando a tag não está eleita: o GIF, o
--     relógio e a animação do baralho param TODOS ao esconder-se o véu;
--   § os quadros do GIF conservam-se na medida NATIVA (1024×576) e ampliam-se
--     por NEAREST no acto de pintar (pixel-art fiel; ~2,4 MiB por quadro, e o
--     stride de user_vars corta a metade) — jamais se pré-escala a 3440×1440,
--     que custaria ~700 MiB n'uma máquina de 7,6 GiB;
--   § SÓ o despertador (30 s) vive sempre — alarme é alarme, em qualquer tag.
--
-- O estado mutável (missões feitas, XP, moedas, alarmes armados, hábitos)
-- persiste em src/assets/global_agenda_state.lua, escripto por este organismo
-- (contracto ficheiro-como-fonte-de-verdade, à imagem de rules.txt).
-- ══════════════════════════════════════════════════════════════════════════

local awful     = require("awful")
local wibox     = require("wibox")
local gears     = require("gears")
local naughty   = require("naughty")
local beautiful = require("beautiful")
local dpi       = beautiful.xresources.apply_dpi
local lgi       = require("lgi")
local cairo     = lgi.cairo
local GLib      = lgi.GLib

local p         = require("src.theme.palette")
local ft        = require("src.theme.typography")
local txt       = require("src.atoms.txt")
local shapes    = require("src.tools.shapes")
local scale_box = require("src.molecules.scale_box")
local agenda_store = require("src.tools.agenda_store")
local cache_manifest = require("src.tools.frame_cache_manifest")
local frame_governor = require("src.tools.frame_governor")
local agenda_rules = require("src.tools.agenda_rules")
local agenda_alarm = require("src.tools.agenda_alarm")
local modelo_sala = require("src.tools.modelo_sala")
local sala_valhalla = require("src.organisms.sala_valhalla")

local DATA = require("src.assets.global_agenda_data")

-- ── Das preferências do utente (user_vars.global_agenda; tudo facultativo) ──
local UGA          = (user_vars and user_vars.global_agenda) or {}
local TAG_NAME     = UGA.tag or "GLOBAL AGENDA"
local GIF_STRIDE   = math.max(1, math.floor(tonumber(UGA.gif_stride) or 2))
local GIF_INTERVAL = (tonumber(UGA.gif_interval) or 0.1) * GIF_STRIDE
local GIF_LOAD_INTERVAL = math.max(0.01, tonumber(UGA.gif_load_interval) or 0.04)
local ALARM_SOUND  = UGA.alarm_sound or "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"
local REWARD_SOUND = UGA.reward_sound or "/usr/share/sounds/freedesktop/stereo/complete.oga"

local CONFIG_DIR = gears.filesystem.get_configuration_dir()
local GIF_PATH   = CONFIG_DIR .. "src/assets/global_agenda_bg.gif"
local STATE_PATH = CONFIG_DIR .. "src/assets/global_agenda_state.lua"
local _cache     = os.getenv("XDG_CACHE_HOME") or ((os.getenv("HOME") or "/tmp") .. "/.cache")
local FRAMES_DIR = _cache .. "/awesome/agenda_bg_v1/"
local GIF_SIGNATURE = cache_manifest.assinatura(GIF_PATH, GIF_STRIDE)

-- O baralho não persegue a taxa physica do monitor: cada passo invalida o
-- leiaute das cartas, donde 165 chamadas seriam trabalho sem ganho perceptível.
local GM = (user_vars and user_vars.game_mode) or {}
local DECK_FPS_MODES = GM.deck_fps_modes or { tonumber(GM.deck_fps) or 60, 45, 30 }
local GIF_RATE_MODES = GM.gif_rate_modes or { 1, 1.5, 0 }
local DECK_FPS = math.max(20, tonumber(DECK_FPS_MODES[1]) or 60)
local DECK_DT = 1 / DECK_FPS
local DECK_DURATION = math.max(0.05,
  tonumber(user_vars.game_mode and user_vars.game_mode.deck_duration) or 0.12)

-- ══════════════════════════════════════════════════════════════════════════
--   LIVRO I — DO ESTADO PERSISTENTE (o pergaminho mutável)
-- ══════════════════════════════════════════════════════════════════════════
local today = agenda_rules.hoje

local state
local function fresh_state()
  return agenda_store.novo_estado(today())
end

local function load_state()
  state = agenda_store.carregar(STATE_PATH, fresh_state())
end

-- Gravação DEBOUNCED: muitas mutações n'um só lance (v.g. série de cliques)
-- produzem UMA escripta, no próximo giro ocioso do laço principal.
local save_pending = false
local function save_state()
  if save_pending then return end
  save_pending = true
  gears.timer.delayed_call(function()
    save_pending = false
    agenda_store.salvar(STATE_PATH, state)
  end)
end

-- Ao virar do dia: zeram-se as missões e os alarmes soados; os hábitos idosos
-- (além de 21 dias) podam-se, que o pergaminho não cresça sem termo.
local function rollover_if_needed()
  local t = today()
  if state.day == t then return false end
  state.day, state.quests_done, state.alarm_fired = t, {}, {}
  local cutoff = os.time() - 21 * 86400
  for d in pairs(state.habits) do
    local y, m, dd = d:match("^(%d+)-(%d+)-(%d+)$")
    if y and os.time { year = tonumber(y), month = tonumber(m), day = tonumber(dd), hour = 12 } < cutoff then
      state.habits[d] = nil
    end
  end
  save_state()
  return true
end

-- ══════════════════════════════════════════════════════════════════════════
--   LIVRO II — DA ECONOMIA DO JOGO (XP, níveis, moedas)
-- ══════════════════════════════════════════════════════════════════════════
local XP_PER_LEVEL = agenda_rules.XP_POR_NIVEL
local level_of = agenda_rules.nivel
local level_progress = agenda_rules.progresso_do_nivel
local rank_of = agenda_rules.patente
local function coins() return agenda_rules.moedas(state.xp, state.spent) end

-- ══════════════════════════════════════════════════════════════════════════
--   LIVRO III — DO CALENDÁRIO EM LÍNGUA PORTUGUESA (sem depender do locale)
-- ══════════════════════════════════════════════════════════════════════════
local date_line = agenda_rules.linha_da_data
local time_block = agenda_rules.periodo_do_dia
local function next_quest() return agenda_rules.proxima_missao(DATA.quests) end

-- ══════════════════════════════════════════════════════════════════════════
--   LIVRO IV — DA FÁBRICA (uma por écran primário)
-- ══════════════════════════════════════════════════════════════════════════
return function(s)
  load_state()
  rollover_if_needed()

  local geo = s.geometry
  local W, H = geo.width, geo.height
  local modo_de_qualidade = 1
  local governador = frame_governor.novo {
    janela = GM.quality_window,
    limite_alto = GM.quality_high,
    limite_baixo = GM.quality_low,
    ao_mudar = function(modo) modo_de_qualidade = modo end,
  }

  local CW = dpi(430)           -- largura de toda carta do baralho
  local refreshers = {}         -- as funcções de refresco, uma por carta
  local invalidar_estampas
  local function refresh_all()
    for _, fn in ipairs(refreshers) do fn() end
    if invalidar_estampas then invalidar_estampas() end
  end

  -- Declarações antecipadas do baralho (as cartas consultam o foco).
  local deck_focus_guard        -- guard(i): não-focada? traz ao foco e devolve true
  local deck_set_target         -- set_target(i)

  -- Aviso rápido (o arauto naughty), com som facultativo.
  local function toast(title, msg, crit, sound)
    naughty.notification {
      title    = title,
      message  = msg,
      urgency  = crit and "critical" or "normal",
      timeout  = crit and 0 or 4,
    }
    if sound and gears.filesystem.file_readable(sound) then
      awful.spawn({ "paplay", sound }, false)
    end
  end

  -- ════════════════════════════════════════════════════════════════════════
  --   CAPÍTULO 1 — O PAPEL DE PAREDE ANIMADO (o GIF da cidade cyberpunk)
  -- ════════════════════════════════════════════════════════════════════════
  local gif_surfaces, gif_frame, gif_w, gif_h = {}, 1, 1024, 576
  local gif_timer, gif_load_timer
  local gif_requested = false
  local geracao_da_carga = 0
  -- Um cairo.Pattern POR QUADRO, forjado UMA vez no pouso do PNG (com o filtro
  -- NEAREST já assente): o antigo cr:get_source() engendrava um invólucro lgi
  -- novo A CADA DESENHO do écran inteiro. — Braga Us.
  local gif_patterns = {}
  local function pattern_of(surf)
    local pat = cairo.Pattern.create_for_surface(surf)
    pat:set_filter(cairo.Filter.NEAREST)
    return pat
  end
  -- O PROGRESSO DA CARGA (alimenta o écran-de-carga do game_mode): done/total
  -- por quadro decodificado; total 0 = indeterminado (o convert ainda lavra).
  local progress_cb, gif_total, gif_done, gif_ready = nil, 0, 0, false
  local gif_presentable = false
  local function notify_progress(stage)
    if progress_cb then progress_cb(gif_done, gif_total, stage) end
  end

  -- O véu de legibilidade: gradiente vertical que aprofunda o nocturno sob as
  -- cartas sem apagar o neon. Memoizado por altura (uma só allocação).
  local veil_memo
  local function veil(h)
    if not veil_memo then
      veil_memo = gears.color {
        type = "linear", from = { 0, 0 }, to = { 0, h },
        stops = {
          { 0,    p.a(p.abyss, 0.60) },
          { 0.35, p.a(p.abyss, 0.28) },
          { 0.75, p.a(p.abyss, 0.45) },
          { 1,    p.a(p.abyss, 0.80) },
        },
      }
    end
    return veil_memo
  end

  local bg_widget = wibox.widget.base.make_widget()
  function bg_widget:draw(_, cr, w, h)
    local pat = gif_patterns[gif_frame]
    if pat then
      -- Ampliação de COBERTURA por NEAREST: o pixel-art fica crespo e fiel, e
      -- o blit é o mais barato que o cairo sabe fazer. O pattern vem PRONTO do
      -- pouso (filtro já assente) — allocação nenhuma por desenho; o translate
      -- sob o scale equivale ao antigo set_source_surface(surf, ox, oy).
      local sc = math.max(w / gif_w, h / gif_h)
      cr:save()
      cr:scale(sc, sc)
      cr:translate((w / sc - gif_w) / 2, (h / sc - gif_h) / 2)
      cr:set_source(pat)
      cr:paint()
      cr:restore()
    else
      cr:set_source(gears.color(p.base))
      cr:paint()
    end
    cr:set_source(veil(h))
    cr:rectangle(0, 0, w, h)
    cr:fill()
  end

  local overlay, anim_timer -- véu e animação, definidos nos capítulos seguintes

  local function gif_start()
    local factor = tonumber(GIF_RATE_MODES[modo_de_qualidade]) or 1
    if factor <= 0 then return end
    if gif_timer then
      gif_timer.timeout = GIF_INTERVAL * factor
      if not gif_timer.started then gif_timer:start() end
      return
    end
    gif_timer = gears.timer {
      timeout   = GIF_INTERVAL * factor,
      autostart = true,
      callback  = function()
        if #gif_surfaces == 0 then return end
        if mousegrabber and mousegrabber.isrunning and mousegrabber.isrunning() then
          return -- não anima durante o mover/redimensionar de janela
        end
        if anim_timer and anim_timer.started then
          return -- a resposta do baralho precede o ornamento do fundo
        end
        if overlay and not overlay.visible then
          gif_timer:stop() -- gate de segurança; hide() já o detém
          return
        end
        gif_frame = (gif_frame % #gif_surfaces) + 1
        bg_widget:emit_signal("widget::redraw_needed")
      end,
    }
  end
  local function gif_stop()
    if gif_timer and gif_timer.started then gif_timer:stop() end
  end

  -- Carga compassada: um quadro por tique, com respiro para entrada e desenho.
  -- Reporta o progresso por quadro — sucesso OU falha avançam o contador, de
  -- sorte que o écran-de-carga jamais estanca n'um PNG corrompido.
  local function load_surfaces_async(paths, geracao_pedida)
    if gif_load_timer then gif_load_timer:stop() end
    local index = 1
    gif_total, gif_done, gif_ready = #paths, 0, false
    notify_progress("A DECODIFICAR A CIDADE")
    gif_load_timer = gears.timer {
      timeout   = GIF_LOAD_INTERVAL,
      autostart = true,
      callback  = function()
        if geracao_pedida ~= geracao_da_carga then
          gif_load_timer:stop(); gif_load_timer = nil
          return
        end
        if anim_timer and anim_timer.started then return end
        if index <= #paths then
          local ok, surf = pcall(gears.surface.load_uncached, paths[index])
          if ok and surf then
            gif_surfaces[#gif_surfaces + 1] = surf
            gif_patterns[#gif_surfaces]     = pattern_of(surf)
            if #gif_surfaces == 1 then
              gif_presentable = true
              gif_w, gif_h = gears.surface.get_size(surf)
              gif_start()
              bg_widget:emit_signal("widget::redraw_needed")
            end
          end
          gif_done = index
          notify_progress("A DECODIFICAR A CIDADE")
          index = index + 1
        else
          gif_load_timer:stop(); gif_load_timer = nil
          gif_ready = true
          notify_progress("PRONTO")
        end
      end,
    }
  end

  -- Provisão dos quadros: cache de PNGs em FRAMES_DIR; em falta, extrai-os o
  -- ImageMagick (convert -coalesce) na medida NATIVA; malogrando tudo, fica a
  -- estampa única do GIF. (O mesmo contracto do lançador — vide app_launcher.)
  local function ensure_gif()
    if gif_requested then return end
    gif_requested = true
    geracao_da_carga = geracao_da_carga + 1
    local geracao_pedida = geracao_da_carga
    local dq = string.format("%q", FRAMES_DIR)
    local cached = cache_manifest.validar(FRAMES_DIR, GIF_SIGNATURE) or 0
    local function collect(n)
      local paths = {}
      for i = 0, n - 1, GIF_STRIDE do
        paths[#paths + 1] = string.format("%sframe_%04d.png", FRAMES_DIR, i)
      end
      load_surfaces_async(paths, geracao_pedida)
    end
    if cached > 0 then
      collect(cached)
    else
        gif_total, gif_done = 0, 0 -- indeterminado: o convert ainda lavra
        notify_progress("A EXTRAHIR OS QUADROS")
        local cmd = string.format(
          "mkdir -p %s && rm -f %sframe_*.png %s.manifest %s.done && convert %q -coalesce +repage %sframe_%%04d.png 2>/dev/null && ls %sframe_*.png 2>/dev/null | wc -l",
          dq, dq, dq, dq, GIF_PATH, dq, dq)
        awful.spawn.easy_async_with_shell(cmd, function(out, _, _, codigo)
          if geracao_pedida ~= geracao_da_carga then return end
          local n = tonumber(out:match("%d+")) or 0
          if codigo == 0 and n > 0 then
            cache_manifest.marcar(FRAMES_DIR, GIF_SIGNATURE, n)
            collect(n)
          else
            local ok, surf = pcall(gears.surface.load_uncached, GIF_PATH)
            if ok and surf then
              gif_surfaces = { surf }
              gif_patterns = { pattern_of(surf) }
              gif_presentable = true
              gif_w, gif_h = gears.surface.get_size(surf)
              bg_widget:emit_signal("widget::redraw_needed")
            end
            gif_ready, gif_presentable = true, true
            notify_progress("PRONTO")
          end
        end)
    end
  end

  -- A EVICTION (chamada pelo game_mode, cache_ttl segundos após a sahida da
  -- tag): despeja os quadros decodificados (~85 MiB a stride 1) e rearma o
  -- pedido — o próximo show() recarrega do cache de PNGs em disco (veloz, sem
  -- convert), por trás do écran-de-carga. JAMAIS evicta com o véu á vista.
  local function release_frames()
    if overlay and overlay.visible then return end
    geracao_da_carga = geracao_da_carga + 1
    gif_stop()
    if gif_load_timer then gif_load_timer:stop(); gif_load_timer = nil end
    gif_surfaces, gif_patterns = {}, {}
    gif_frame, gif_requested, gif_ready, gif_presentable = 1, false, false, false
    gif_total, gif_done = 0, 0
    collectgarbage("collect") -- os invólucros lgi soltam as superfícies C já
  end

  -- ════════════════════════════════════════════════════════════════════════
  --   CAPÍTULO 2 — PEÇAS MIÚDAS DAS CARTAS (barras, fileiras, chips)
  --   ESTÉTICA MILITAR-TECH (decreto do operador): nada de cantos redondos —
  --   toda fórma é CHANFRADA a 45º (o idioma da concha de governo, kit .tagctl
  --   / .tagctl__b), as barras são RECTAS e duras, e cada painel ostenta banda
  --   sólida de commando, faixa de perigo e colchetes de canto.
  -- ════════════════════════════════════════════════════════════════════════
  -- As fórmas-padrão: o painel decepa tl+br a 12px (identidade angular); as
  -- peças miúdas (chips, fileiras, células) decepam tl+br a 3-5px.
  local MIL_CUT     = dpi(12)
  local MIL_SHAPE   = shapes.chamfer(MIL_CUT, { tl = true, tr = false, br = true, bl = false })
  local CHIP_SHAPE  = shapes.chamfer(dpi(3), { tl = true, tr = false, br = true, bl = false })
  local ROW_SHAPE   = shapes.chamfer(dpi(4), { tl = true, tr = false, br = true, bl = false })
  local CELL_SHAPE  = shapes.chamfer(dpi(5), { tl = true, tr = false, br = true, bl = false })

  local function hud_bar(value, max, color, h)
    return wibox.widget {
      max_value        = max,
      value            = value,
      forced_height    = h or dpi(8),
      color            = color,
      background_color = p.a(p.raised, 0.9),
      border_width     = 0,
      shape            = gears.shape.rectangle, -- barra DURA, sem arredondo (militar)
      bar_shape        = gears.shape.rectangle,
      widget           = wibox.widget.progressbar,
    }
  end

  -- Fileira clicável com fundo que reluz ao sobrevoo. on_click corre SÓ com a
  -- carta em foco (deck_focus_guard traz a carta ao foco no primeiro clique).
  local function hot_row(inner, card_ix, on_click)
    local row = wibox.widget {
      { inner, left = dpi(6), right = dpi(6), top = dpi(2), bottom = dpi(2), widget = wibox.container.margin },
      bg     = p.transparent,
      shape  = ROW_SHAPE,
      widget = wibox.container.background,
    }
    row:connect_signal("mouse::enter", function()
      row.bg = p.a(p.v500, 0.14)
      local cw = mouse.current_wibox
      if cw then cw.cursor = "hand1" end
    end)
    row:connect_signal("mouse::leave", function()
      row.bg = p.transparent
      local cw = mouse.current_wibox
      if cw then cw.cursor = "left_ptr" end
    end)
    row:buttons(gears.table.join(awful.button({}, 1, function()
      if deck_focus_guard(card_ix) then return end
      on_click()
    end)))
    return row
  end

  -- chip_wrap veste uma caixa txt JÁ EXISTENTE (mutável pelo chamador);
  -- chip forja um chip estático de texto fixo.
  local function chip_wrap(tbox, color)
    return wibox.widget {
      {
        tbox,
        left = dpi(7), right = dpi(7), top = dpi(2), bottom = dpi(2),
        widget = wibox.container.margin,
      },
      bg                 = p.a(color or p.v500, 0.14),
      shape              = CHIP_SHAPE, -- chanfrado tl+br (o botão da concha, kit .tagctl__b)
      shape_border_width = dpi(1),
      shape_border_color = p.a(color or p.v500, 0.5),
      widget             = wibox.container.background,
    }
  end
  local function chip(text, color)
    return chip_wrap(txt { role = "micro", text = text, color = color or p.text_primary, align = "center" }, color)
  end

  -- ── mil_panel — a MOLDURA MILITAR das cartas da agenda ────────────────────
  -- Substitue, SÓ n'este organismo, a moldura arredondada de molecules/panel:
  --   § contorno chanfrado tl+br a 12px (aresta de line_base, 1px);
  --   § banda de commando SÓLIDA na côr accent, título em TINTA ESCURA (v975,
  --     a inversão sobre paradas claras) + designação militar á direita;
  --   § faixa de PERIGO (hazard 45º) no remate direito da banda;
  --   § corpo com malha hexagonal e scanlines ténues (texturas do kit);
  --   § colchetes de canto GROSSOS (2px) nos vértices rectos, e realce das
  --     arestas chanfradas — em logar dos ticks finos do painel civil.
  --   DOMÍNIO: opts { title, code, accent, w, body }. CONTRA-DOMÍNIO: widget.
  local function mil_panel(opts)
    local accent   = opts.accent or p.v500
    local header_h = dpi(22)
    local haz_w    = dpi(46)
    local pad      = dpi(10)

    local header = wibox.widget {
      {
        {
          txt { role = "title", text = opts.title, upper = true, color = p.v975 },
          nil,
          txt { role = "micro", text = opts.code or "", color = p.a(p.v975, 0.85), align = "right" },
          layout = wibox.layout.align.horizontal,
        },
        left = pad, right = haz_w + dpi(6),
        widget = wibox.container.margin,
      },
      forced_height = header_h,
      bg            = p.transparent, -- a banda pinta-se no bgimage, atrás
      widget        = wibox.container.background,
    }

    local body_wrap = wibox.widget {
      opts.body,
      left = pad, right = pad, top = dpi(8), bottom = pad,
      widget = wibox.container.margin,
    }

    -- O pintor VERDADEIRO da decoração (banda, hazard, malha, scanlines,
    -- colchetes) — corre UMA vez por medida, sobre a superfície-memo infra.
    local function render_decoration(cr, w, h)
      cr:save()
      MIL_SHAPE(cr, w, h)
      cr:clip()
      -- a banda de commando: accent sólido com leve gradiente de profundidade
      cr:set_source(gears.color {
        type = "linear", from = { 0, 0 }, to = { 0, header_h },
        stops = { { 0, accent }, { 1, p.a(accent, 0.72) } },
      })
      cr:rectangle(0, 0, w, header_h)
      cr:fill()
      -- a faixa de perigo, no remate direito da banda (tinta escura, meia-voz)
      cr:save()
      cr:translate(w - haz_w, 0)
      shapes.hazard(cr, haz_w, header_h, { color = p.v975, band = dpi(3), gap = dpi(5), alpha = 0.55 })
      cr:restore()
      -- o corpo: malha hexagonal + scanlines, ambas ténues (texturas do kit)
      cr:save()
      cr:translate(0, header_h)
      shapes.hex_mesh(cr, w, h - header_h, { color = accent, alpha = 0.045, spacing = dpi(9) })
      shapes.scanlines(cr, w, h - header_h, { color = accent, alpha = 0.05, spacing = dpi(3) })
      cr:restore()
      -- régua DURA sob a banda (nada de gradiente que se esvae: militar é recto)
      cr:set_source(gears.color(p.a(accent, 0.9)))
      cr:rectangle(0, header_h, w, dpi(1))
      cr:fill()
      cr:restore()
      -- colchetes de canto (2px, accent): vértices RECTOS tr+bl levam o "L";
      -- os chanfrados tl+br levam o realce da própria diagonal.
      local bk, lw = dpi(12), dpi(2)
      cr:set_line_width(lw)
      cr:set_source(gears.color(p.a(accent, 0.95)))
      cr:move_to(w - bk, 1);  cr:line_to(w - 1, 1);  cr:line_to(w - 1, bk);     cr:stroke()
      cr:move_to(1, h - bk);  cr:line_to(1, h - 1);  cr:line_to(bk, h - 1);     cr:stroke()
      cr:move_to(0, MIL_CUT); cr:line_to(MIL_CUT, 0);                            cr:stroke()
      cr:move_to(w - MIL_CUT, h); cr:line_to(w, h - MIL_CUT);                    cr:stroke()
    end

    -- MEMO DA DECORAÇÃO (LEMMA DA TELA GRAVADA): o bgimage do background é
    -- invocado a CADA pintura, e a malha hexagonal + scanlines + hazard somam
    -- centenas de traços por carta — que o tique do GIF de fundo (16,7 qps,
    -- écran inteiro) tornava a riscar sete vezes por quadro. Grava-se UMA vez
    -- por medida (a medida da carta é constante: o scale_box escala por matriz
    -- na pintura, não no layout) e d'ahi por diante só se blita. — Braga Us.
    local memo_surf, memo_w, memo_h
    local function decoration(_, cr, w, h)
      if not memo_surf or memo_w ~= w or memo_h ~= h then
        memo_surf = cairo.ImageSurface(cairo.Format.ARGB32, math.ceil(w), math.ceil(h))
        render_decoration(cairo.Context(memo_surf), w, h)
        memo_w, memo_h = w, h
      end
      cr:set_source_surface(memo_surf, 0, 0)
      cr:paint()
    end

    local outer = wibox.widget {
      {
        header,
        body_wrap,
        layout = wibox.layout.fixed.vertical,
      },
      bg = gears.color {
        type = "linear", from = { 0, 0 }, to = { 0, 400 },
        stops = { { 0, p.a(p.panel_hi, 0.95) }, { 1, p.a(p.panel, 0.94) } },
      },
      bgimage            = decoration,
      shape              = MIL_SHAPE,
      shape_border_width = dpi(1),
      shape_border_color = p.line_base,
      widget             = wibox.container.background,
    }
    if opts.w then outer.forced_width = opts.w end
    return outer
  end

  -- ════════════════════════════════════════════════════════════════════════
  --   CAPÍTULO 3 — AS CARTAS DO BARALHO
  -- ════════════════════════════════════════════════════════════════════════

  -- ── CARTA 1 · HOJE: relógio grande, data, bloco do dia, próxima missão ────
  local clock_hm    = txt { role = "title", text = "--:--", align = "center", color = p.glow_ice }
  clock_hm.font     = ft.display_family .. " 32"
  local clock_date  = txt { role = "label", text = date_line(), align = "center", color = p.text_heading }
  local clock_block = txt { role = "value", text = time_block(), align = "center", color = p.data2 }
  local clock_next  = txt { role = "label", text = "", align = "center", color = p.text_body }
  local hud_lv_t    = txt { role = "micro", text = "LV 1", color = p.v300, align = "center" }
  local hud_xp_t    = txt { role = "micro", text = "XP 0", color = p.data2, align = "center" }
  local hud_coin_t  = txt { role = "micro", text = "⬡ 0", color = p.data5, align = "center" }
  local hud_lv      = chip_wrap(hud_lv_t, p.v300)
  local hud_xp      = chip_wrap(hud_xp_t, p.data2)
  local hud_coin    = chip_wrap(hud_coin_t, p.data5)

  local function refresh_clock()
    clock_hm:set_text(os.date("%H:%M"))
    clock_date:set_text(date_line())
    clock_block:set_text(time_block())
    local q, d = next_quest()
    if q then
      clock_next:set_span(string.format("PRÓXIMA MISSÃO %s %s — EM %dH%02d",
        q.time, q.name, math.floor(d / 60), d % 60), p.text_body)
    else
      clock_next:set_text("")
    end
    hud_lv_t:set_span("LV " .. level_of(state.xp) .. " · " .. rank_of(state.xp), p.v300)
    hud_xp_t:set_span("XP " .. math.floor(state.xp), p.data2)
    hud_coin_t:set_span("⬡ " .. coins(), p.data5)
  end
  refreshers[#refreshers + 1] = refresh_clock

  local card_today = mil_panel {
    title = "HOJE — CENTRAL PESSOAL", code = "OPS-00",
    w = CW, accent = p.v500,
    body = wibox.widget {
      clock_hm,
      clock_date,
      clock_block,
      clock_next,
      {
        nil,
        { hud_lv, hud_xp, hud_coin, spacing = dpi(6), layout = wibox.layout.fixed.horizontal },
        nil,
        expand = "none",
        layout = wibox.layout.align.horizontal,
      },
      spacing = dpi(4),
      layout  = wibox.layout.fixed.vertical,
    },
  }

  -- ── CARTA 2 · PLAYER: nível, XP, habilidades, títulos, carteira ──────────
  local xp_bar   = hud_bar(0, 1, p.v500, dpi(10))
  local xp_label = txt { role = "micro", text = "", color = p.text_muted, align = "right" }

  -- As seis barras de habilidade. NOTA DE GEOMETRIA (vide a memória do vcenter):
  -- n'uma fileira horizontal o filho é ESTICADO à altura da fileira; a barra
  -- fina centra-se por MARGEM explícita (top/bottom), não por place.
  local SKILL_COLORS = { p.data1, p.data2, p.data3, p.data4, p.data5, p.graph_up }
  local skills_col = { spacing = dpi(4), layout = wibox.layout.fixed.vertical }
  for i, sk in ipairs(DATA.player.skills) do
    skills_col[#skills_col + 1] = wibox.widget {
      { txt { role = "micro", text = sk.name, color = p.text_body }, forced_width = dpi(126), layout = wibox.layout.fixed.horizontal },
      {
        hud_bar(sk.value, 10, SKILL_COLORS[((i - 1) % #SKILL_COLORS) + 1], dpi(7)),
        top = dpi(5), bottom = dpi(4), left = dpi(8), right = dpi(8),
        widget = wibox.container.margin,
      },
      { txt { role = "micro", text = tostring(sk.value), color = p.text_primary, align = "right" }, forced_width = dpi(26), layout = wibox.layout.fixed.horizontal },
      layout = wibox.layout.align.horizontal,
    }
  end

  local title_chips = { spacing = dpi(5), layout = wibox.layout.fixed.horizontal }
  for _, t in ipairs(DATA.player.titles) do
    title_chips[#title_chips + 1] = chip("🏅 " .. t, p.data2)
  end
  local locked_chips = { spacing = dpi(5), layout = wibox.layout.fixed.horizontal }
  for i, t in ipairs(DATA.player.titles_locked) do
    if i <= 3 then locked_chips[#locked_chips + 1] = chip("🔒 " .. t, p.text_faint) end
  end

  local function refresh_player()
    xp_bar.value = level_progress(state.xp)
    xp_bar.max_value = 1
    xp_label:set_text(string.format("LV %d · %d/%d XP P/ O PRÓXIMO NÍVEL",
      level_of(state.xp), math.floor(state.xp) % XP_PER_LEVEL, XP_PER_LEVEL))
  end
  refreshers[#refreshers + 1] = refresh_player

  local card_player = mil_panel {
    title = "PLAYER — " .. DATA.player.name, code = "UNIT-01",
    w = CW, accent = p.data5,
    body = wibox.widget {
      txt { role = "label", text = DATA.player.class, color = p.glow_soft },
      xp_bar,
      xp_label,
      { forced_height = dpi(4), layout = wibox.layout.fixed.vertical },
      wibox.widget(skills_col),
      { forced_height = dpi(4), layout = wibox.layout.fixed.vertical },
      wibox.widget(title_chips),
      wibox.widget(locked_chips),
      txt { role = "micro", text = DATA.player.wallet, color = p.text_muted },
      spacing = dpi(4),
      layout  = wibox.layout.fixed.vertical,
    },
  }

  -- ── CARTA 3 · MISSÕES DE HOJE (a rotina; clique = cumprir/desfazer) ──────
  local quest_boxes = {}   -- [id] = { check=txt, name=txt }
  local quest_bar   = hud_bar(0, #DATA.quests, p.data2, dpi(9))
  local quest_sum   = txt { role = "micro", text = "", color = p.text_muted, align = "right" }
  local CARD_QUESTS_IX = 3

  local function refresh_quests()
    local done, xp_today = 0, 0
    for _, q in ipairs(DATA.quests) do
      local is_done = state.quests_done[q.id] and true or false
      if is_done then done = done + 1; xp_today = xp_today + q.xp end
      local b = quest_boxes[q.id]
      if b then
        b.check:set_span(is_done and "☑" or "☐", is_done and p.ok or p.text_muted)
        b.name:set_span(q.name, is_done and p.text_faint or p.text_primary)
      end
    end
    quest_bar.value = done
    quest_sum:set_text(string.format("%d/%d CUMPRIDAS · +%d XP HOJE", done, #DATA.quests, xp_today))
  end
  refreshers[#refreshers + 1] = refresh_quests

  local quest_rows = { spacing = dpi(2), layout = wibox.layout.fixed.vertical }
  for _, q in ipairs(DATA.quests) do
    local check = txt { role = "value", text = "☐", color = p.text_muted, align = "center" }
    local name  = txt { role = "cell", text = q.name, color = p.text_primary }
    quest_boxes[q.id] = { check = check, name = name }
    local inner = wibox.widget {
      { txt { role = "cell_bold", text = q.time, color = p.data2 }, forced_width = dpi(58), layout = wibox.layout.fixed.horizontal },
      { name, left = dpi(4), widget = wibox.container.margin },
      {
        chip("+" .. q.xp .. "XP", p.v300),
        { check, forced_width = dpi(26), layout = wibox.layout.fixed.horizontal },
        spacing = dpi(6),
        layout  = wibox.layout.fixed.horizontal,
      },
      layout = wibox.layout.align.horizontal,
    }
    quest_rows[#quest_rows + 1] = hot_row(inner, CARD_QUESTS_IX, function()
      if state.quests_done[q.id] then
        state.quests_done[q.id] = nil
        state.xp = math.max(0, state.xp - q.xp)
      else
        state.quests_done[q.id] = true
        state.xp = state.xp + q.xp
        toast("✅ MISSÃO CUMPRIDA", q.name .. "  →  +" .. q.xp .. " XP", false, REWARD_SOUND)
      end
      save_state()
      refresh_all()
    end)
  end

  local card_quests = mil_panel {
    title = "MISSÕES DE HOJE", code = "OPS-02",
    w = CW, accent = p.data2,
    body = wibox.widget {
      wibox.widget(quest_rows),
      { forced_height = dpi(4), layout = wibox.layout.fixed.vertical },
      quest_bar,
      quest_sum,
      spacing = dpi(3),
      layout  = wibox.layout.fixed.vertical,
    },
  }

  -- ── CARTA 4 · ALARMES DA ROTINA (armar/desarmar; o sino soa à hora) ──────
  local alarm_boxes = {}
  local alarm_next  = txt { role = "label", text = "", color = p.glow_hot }
  local CARD_ALARMS_IX = 4

  local function refresh_alarms()
    for _, q in ipairs(DATA.quests) do
      local armed = state.alarms_on[q.id] ~= false
      local b = alarm_boxes[q.id]
      if b then
        b.bell:set_span(armed and "󰂚 ARMADO" or "󰂛 OFF", armed and p.ok or p.text_faint)
        b.name:set_span(q.time .. "  " .. q.name, armed and p.text_primary or p.text_faint)
      end
    end
    local q, d = next_quest()
    if q then
      alarm_next:set_span(string.format("PRÓXIMO SINO → %s %s (EM %dH%02d)",
        q.time, q.name, math.floor(d / 60), d % 60), p.glow_hot)
    end
  end
  refreshers[#refreshers + 1] = refresh_alarms

  local alarm_rows = { spacing = dpi(2), layout = wibox.layout.fixed.vertical }
  for _, q in ipairs(DATA.quests) do
    local bell = txt { role = "micro", text = "", align = "right" }
    local name = txt { role = "cell", text = "" }
    alarm_boxes[q.id] = { bell = bell, name = name }
    local inner = wibox.widget {
      name,
      nil,
      bell,
      layout = wibox.layout.align.horizontal,
    }
    alarm_rows[#alarm_rows + 1] = hot_row(inner, CARD_ALARMS_IX, function()
      -- Nada de `X and false or nil` (que dá sempre nil): permuta-se por if/else.
      if state.alarms_on[q.id] == false then
        state.alarms_on[q.id] = nil    -- rearma (omisso = armado)
      else
        state.alarms_on[q.id] = false  -- desarma
      end
      save_state()
      refresh_alarms()
    end)
  end

  local card_alarms = mil_panel {
    title = "ALARMES DA ROTINA", code = "SIG-03",
    w = CW, accent = p.crit,
    body = wibox.widget {
      alarm_next,
      { forced_height = dpi(2), layout = wibox.layout.fixed.vertical },
      wibox.widget(alarm_rows),
      spacing = dpi(3),
      layout  = wibox.layout.fixed.vertical,
    },
  }

  -- ── CARTA 5 · HÁBITOS — A SEMANA EM PIPS (clique = hábito de hoje) ───────
  local habit_boxes = {}
  local CARD_HABITS_IX = 5

  local function habit_streak(id)
    local n, t = 0, os.time()
    if not (state.habits[today()] or {})[id] then t = t - 86400 end
    while true do
      local d = os.date("%Y-%m-%d", t)
      if (state.habits[d] or {})[id] then n = n + 1; t = t - 86400 else break end
    end
    return n
  end

  local function refresh_habits()
    for _, hb in ipairs(DATA.habits) do
      local b = habit_boxes[hb.id]
      if b then
        local pips = {}
        for off = 6, 0, -1 do
          local d = os.date("%Y-%m-%d", os.time() - off * 86400)
          local hit = (state.habits[d] or {})[hb.id]
          pips[#pips + 1] = string.format("<span foreground='%s'>%s</span>",
            hit and p.ok or p.text_disabled, hit and "◆" or "◇")
        end
        b.pips.markup = table.concat(pips, " ")
        local done_today = (state.habits[today()] or {})[hb.id]
        b.check:set_span(done_today and "☑" or "☐", done_today and p.ok or p.text_muted)
        local st = habit_streak(hb.id)
        b.streak:set_span(st > 0 and ("🔥" .. st) or "—", st > 0 and p.data3 or p.text_faint)
      end
    end
  end
  refreshers[#refreshers + 1] = refresh_habits

  local habit_rows = { spacing = dpi(3), layout = wibox.layout.fixed.vertical }
  for _, hb in ipairs(DATA.habits) do
    local pips   = wibox.widget { markup = "", font = ft.cell, widget = wibox.widget.textbox }
    local check  = txt { role = "value", text = "☐", align = "center" }
    local streak = txt { role = "micro", text = "—", align = "right" }
    habit_boxes[hb.id] = { pips = pips, check = check, streak = streak }
    local inner = wibox.widget {
      { txt { role = "cell", text = hb.name, color = p.text_primary }, forced_width = dpi(170), layout = wibox.layout.fixed.horizontal },
      { pips, left = dpi(4), widget = wibox.container.margin },
      {
        { streak, forced_width = dpi(42), layout = wibox.layout.fixed.horizontal },
        { check, forced_width = dpi(26), layout = wibox.layout.fixed.horizontal },
        spacing = dpi(4),
        layout  = wibox.layout.fixed.horizontal,
      },
      layout = wibox.layout.align.horizontal,
    }
    habit_rows[#habit_rows + 1] = hot_row(inner, CARD_HABITS_IX, function()
      local day = today()
      state.habits[day] = state.habits[day] or {}
      if state.habits[day][hb.id] then
        state.habits[day][hb.id] = nil
        state.xp = math.max(0, state.xp - hb.xp)
      else
        state.habits[day][hb.id] = true
        state.xp = state.xp + hb.xp
        toast("💎 HÁBITO REGISTRADO", hb.name .. "  →  +" .. hb.xp .. " XP", false, REWARD_SOUND)
      end
      save_state()
      refresh_all()
    end)
  end

  local card_habits = mil_panel {
    title = "HÁBITOS — SEMANA", code = "DISC-04",
    w = CW, accent = p.ok,
    body = wibox.widget {
      wibox.widget(habit_rows),
      txt { role = "micro", text = "◆ FEITO · ◇ POR FAZER — OS 7 ÚLTIMOS DIAS, HOJE À DIREITA", color = p.text_faint },
      spacing = dpi(5),
      layout  = wibox.layout.fixed.vertical,
    },
  }

  -- ── CARTA 6 · ÁREAS DA VIDA (chips → abre a página do Notion) ────────────
  local CARD_AREAS_IX = 6
  local area_grid = wibox.widget {
    forced_num_cols = 4,
    spacing         = dpi(6),
    homogeneous     = true,
    expand          = true,
    layout          = wibox.layout.grid,
  }
  for _, ar in ipairs(DATA.areas) do
    local cell = wibox.widget {
      {
        {
          txt { role = "value", text = ar.emoji, align = "center" },
          txt { role = "micro", text = ar.name, color = p.text_body, align = "center" },
          spacing = dpi(1),
          layout  = wibox.layout.fixed.vertical,
        },
        top = dpi(5), bottom = dpi(5), left = dpi(2), right = dpi(2),
        widget = wibox.container.margin,
      },
      bg                 = p.a(p.raised, 0.75),
      shape              = CELL_SHAPE, -- célula chanfrada (militar)
      shape_border_width = dpi(1),
      shape_border_color = p.line_dim,
      widget             = wibox.container.background,
    }
    cell:connect_signal("mouse::enter", function()
      cell.bg = p.a(p.v700, 0.5); cell.shape_border_color = p.line_bright
      local cw = mouse.current_wibox
      if cw then cw.cursor = "hand1" end
    end)
    cell:connect_signal("mouse::leave", function()
      cell.bg = p.a(p.raised, 0.75); cell.shape_border_color = p.line_dim
      local cw = mouse.current_wibox
      if cw then cw.cursor = "left_ptr" end
    end)
    cell:buttons(gears.table.join(awful.button({}, 1, function()
      if deck_focus_guard(CARD_AREAS_IX) then return end
      awful.spawn({ "xdg-open", ar.url }, false)
    end)))
    area_grid:add(cell)
  end

  local card_areas = mil_panel {
    title = "ÁREAS DA VIDA", code = "SEC-05",
    w = CW, accent = p.data3,
    body = wibox.widget {
      area_grid,
      txt { role = "micro", text = "CLIQUE → ABRE A CENTRAL DE CONTROLE NO NOTION", color = p.text_faint },
      spacing = dpi(5),
      layout  = wibox.layout.fixed.vertical,
    },
  }

  -- ── CARTA 7 · LOJA DE RECOMPENSAS (moedas ⬡ = XP; resgate ao clique) ─────
  local shop_boxes = {}
  local shop_saldo = txt { role = "label", text = "", color = p.data5 }
  local CARD_SHOP_IX = 7

  local function refresh_shop()
    shop_saldo:set_span("SALDO ⬡ " .. coins() .. "  ·  1 XP = 1 MOEDA", p.data5)
    for _, it in ipairs(DATA.shop) do
      local b = shop_boxes[it.name]
      if b then
        if state.owned[it.name] then
          b.status:set_span("✔ RESGATADA", p.ok)
          b.name:set_span(it.name, p.text_faint)
        elseif coins() >= it.cost then
          b.status:set_span("RESGATAR", p.data4)
          b.name:set_span(it.name, p.text_primary)
        else
          b.status:set_span("⬡ " .. it.cost, p.text_faint)
          b.name:set_span(it.name, p.text_muted)
        end
      end
    end
  end
  refreshers[#refreshers + 1] = refresh_shop

  local shop_rows = { spacing = dpi(1), layout = wibox.layout.fixed.vertical }
  for _, it in ipairs(DATA.shop) do
    local name   = txt { role = "cell", text = it.name }
    local cost   = txt { role = "cell_bold", text = "⬡ " .. it.cost, color = p.data2, align = "right" }
    local status = txt { role = "micro", text = "", align = "right" }
    shop_boxes[it.name] = { name = name, status = status }
    local inner = wibox.widget {
      name,
      nil,
      {
        { cost, forced_width = dpi(70), layout = wibox.layout.fixed.horizontal },
        { status, forced_width = dpi(92), layout = wibox.layout.fixed.horizontal },
        spacing = dpi(8),
        layout  = wibox.layout.fixed.horizontal,
      },
      layout = wibox.layout.align.horizontal,
    }
    shop_rows[#shop_rows + 1] = hot_row(inner, CARD_SHOP_IX, function()
      if state.owned[it.name] then return end
      if coins() >= it.cost then
        state.spent = state.spent + it.cost
        state.owned[it.name] = true
        toast("🪙 RECOMPENSA RESGATADA", it.name .. "  →  −⬡ " .. it.cost, false, REWARD_SOUND)
        save_state()
        refresh_all()
      else
        toast("⬡ SALDO INSUFICIENTE", "Faltam ⬡ " .. (it.cost - coins()) .. " para " .. it.name)
      end
    end)
  end

  local card_shop = mil_panel {
    title = "LOJA DE RECOMPENSAS", code = "REQ-06",
    w = CW, accent = p.data4,
    body = wibox.widget {
      shop_saldo,
      { forced_height = dpi(2), layout = wibox.layout.fixed.vertical },
      wibox.widget(shop_rows),
      spacing = dpi(3),
      layout  = wibox.layout.fixed.vertical,
    },
  }

  -- ════════════════════════════════════════════════════════════════════════
  --   CAPÍTULO 4 — O BARALHO (deck) E O VÉU (a wibox de tela inteira)
  -- ════════════════════════════════════════════════════════════════════════
  local CARDS = { card_today, card_player, card_quests, card_alarms, card_habits, card_areas, card_shop }
  local N = #CARDS

  -- A geometria do trilho: o foco assenta a 42% da altura; a carta seguinte
  -- espreita do rodapé; a passada recolhe-se ao alto, menor e mais tênue.
  local FOCUS_Y, SPREAD_BELOW, SPREAD_ABOVE = H * 0.42, H * 0.46, H * 0.17

  -- Funcção do trilho (Braga Us). DOMÍNIO: t = i − pos (a distância da carta i
  -- ao foco, em cartas). CONTRA-DOMÍNIO: (y do CENTRO, escala, opacidade).
  local function slot(t)
    if t >= 0 then
      return FOCUS_Y + t * SPREAD_BELOW,
             1 / (1 + 0.38 * t),
             math.max(0, 1 - 0.42 * t)
    end
    local u = -t
    return FOCUS_Y - u * SPREAD_ABOVE,
           math.max(0.55, 1 - 0.16 * u),
           math.max(0, 1 - 0.50 * u)
  end

  local deck_layout = wibox.layout.manual()
  local boxes = {}
  for i, card in ipairs(CARDS) do
    local sb = scale_box(card)
    boxes[i] = sb
    deck_layout:add_at(sb, { x = W / 2, y = H + dpi(100) }) -- nascem sob o rodapé
  end
  invalidar_estampas = function()
    for _, caixa in ipairs(boxes) do caixa:invalidate_snapshot() end
  end

  local pos, target = 1, 1

  -- Alturas medidas das cartas (para centrar o y). Medem-se no primeiro
  -- assentamento e memoizam-se; a carta tem largura CW fixa.
  local card_h = {}
  local measure_ctx = { screen = s, dpi = beautiful.xresources.get_dpi(s) }
  local function height_of(i)
    if not card_h[i] then
      local _, ch = wibox.widget.base.fit_widget(deck_layout, measure_ctx, CARDS[i], CW, H)
      card_h[i] = ch or dpi(300)
    end
    return card_h[i]
  end

  local dots = {}
  local last_focused
  local function apply_positions()
    for i, sb in ipairs(boxes) do
      local t = i - pos
      local yc, sc, op = slot(t)
      if op <= 0.01 then
        sb.visible = false
      else
        sb.visible = true
        sb.opacity = op
        sb:set_scale(sc)
        local ch = height_of(i)
        deck_layout:move_widget(sb, {
          x = (W - CW * sc) / 2,
          y = yc - (ch * sc) / 2,
        })
      end
    end
    -- O trilho de pontos só se repinta quando o FOCO muda de carta (poupa-se
    -- o churn de markup a cada tique da animação).
    local focused = math.max(1, math.min(N, math.floor(pos + 0.5)))
    if focused ~= last_focused then
      last_focused = focused
      for i, d in ipairs(dots) do
        d:set_span(i == focused and "◆" or "◇", i == focused and p.glow_core or p.text_faint)
      end
    end
  end

  local inicio_da_animacao, posicao_inicial, ultimo_quadro
  local deck_dt_atual = DECK_DT
  local function descongelar_cartas()
    for _, caixa in ipairs(boxes) do caixa:thaw() end
  end
  local function animate()
    inicio_da_animacao = GLib.get_monotonic_time()
    ultimo_quadro = inicio_da_animacao
    posicao_inicial = pos
    for indice, caixa in ipairs(boxes) do
      if caixa.visible or indice == target then
        caixa:freeze(measure_ctx, CW, height_of(indice))
      end
    end
    if anim_timer and anim_timer.started then return end
    anim_timer = anim_timer or gears.timer {
      timeout  = DECK_DT,
      callback = function()
        local agora = GLib.get_monotonic_time()
        local modo_anterior = modo_de_qualidade
        governador:observar((agora - ultimo_quadro) / 1e6, deck_dt_atual)
        if modo_de_qualidade ~= modo_anterior then
          local fps = tonumber(DECK_FPS_MODES[modo_de_qualidade]) or DECK_FPS
          deck_dt_atual = 1 / math.max(20, fps)
          anim_timer.timeout = deck_dt_atual
          gif_stop()
          gif_start()
        end
        ultimo_quadro = agora
        local fraccao = (agora - inicio_da_animacao)
          / (DECK_DURATION * 1e6)
        if fraccao >= 1 then
          pos = target
          anim_timer:stop()
          descongelar_cartas()
        else
          local curva = 1 - (1 - fraccao) ^ 3
          pos = posicao_inicial + (target - posicao_inicial) * curva
        end
        apply_positions()
      end,
    }
    anim_timer:start()
  end

  deck_set_target = function(i)
    target = math.max(1, math.min(N, i))
    animate()
  end

  -- O guardião do foco: clicando-se n'uma carta que NÃO está ao centro, o
  -- baralho a traz ao foco e o clique morre ahi (devolve true).
  deck_focus_guard = function(i)
    if math.abs(pos - i) > 0.35 or target ~= i then
      deck_set_target(i)
      return true
    end
    return false
  end

  -- ── O trilho de pontos (à direita): um lozango por carta; clique = salto ──
  local dots_col = { spacing = dpi(10), layout = wibox.layout.fixed.vertical }
  for i = 1, N do
    local d = txt { role = "value", text = "◇", color = p.text_faint, align = "center" }
    dots[i] = d
    local btn = wibox.widget { d, forced_width = dpi(20), forced_height = dpi(16), layout = wibox.layout.fixed.horizontal }
    btn:buttons(gears.table.join(awful.button({}, 1, function() deck_set_target(i) end)))
    dots_col[#dots_col + 1] = btn
  end
  local dots_widget = wibox.widget(dots_col)
  deck_layout:add_at(dots_widget, { x = W - dpi(34), y = H / 2 - (N * dpi(26)) / 2 })

  -- ── O letreiro (Xirod) e a dica de rolagem ────────────────────────────────
  local wordmark = txt { role = "title", text = "GLOBAL AGENDA", color = p.a(p.glow_soft, 0.92) }
  wordmark.font = ft.display_family .. " 22"
  local wordsub = txt { role = "micro", text = "SEGUNDO CÉREBRO // NOTION SYNC " .. DATA.synced_at, color = p.text_muted }
  local wordmark_block = wibox.widget {
    wordmark, wordsub, spacing = dpi(2), layout = wibox.layout.fixed.vertical,
  }
  deck_layout:add_at(wordmark_block, { x = dpi(28), y = dpi(18) })

  local hint = txt { role = "micro", text = "SCROLL ▼ NAVEGA O BARALHO · MEIO = INÍCIO", color = p.a(p.text_muted, 0.8), align = "center" }
  local hint_block = wibox.widget { hint, forced_width = dpi(360), layout = wibox.layout.fixed.horizontal }
  deck_layout:add_at(hint_block, { x = W / 2 - dpi(180), y = H - dpi(46) })

  -- ── O VÉU: wibox de écran inteiro, typo "desktop" (JAZ SOB os clientes e o
  --    picom não lhe applica desfoque — é janela opaca, sem forma recortada). ──
  overlay = wibox {
    screen  = s,
    type    = "desktop",
    visible = false,
    ontop   = false,
    x       = geo.x,
    y       = geo.y,
    width   = W,
    height  = H,
    bg      = p.base,
  }
  local sala = sala_valhalla {
    largura = W,
    modelo = modelo_sala.formar(state, DATA, agenda_rules),
    retrato = CONFIG_DIR .. "src/assets/vis/neutra.png",
  }
  local remover_estado_vis, remover_progresso_vis
  if s.vis_window and s.vis_window.on_state then
    remover_estado_vis = s.vis_window:on_state(function(estado)
      sala:_sala_definir_estado_vis(estado)
    end)
  end
  if s.vis_window and s.vis_window.on_progress then
    remover_progresso_vis = s.vis_window:on_progress(function(dado)
      sala:_sala_atualizar_vis(dado)
    end)
  end
  local sala_com_margem = wibox.widget {
    sala,
    top = dpi(GM.topbar_h or 48), bottom = dpi(GM.deck_h or 58),
    widget = wibox.container.margin,
  }
  overlay:setup {
    bg_widget,
    sala_com_margem,
    layout = wibox.layout.stack,
  }

  -- A sala é simultânea: roda e botão central já não movimentam baralho algum.
  overlay:buttons({})

  -- Recompõe o domínio geométrico após alteração do écran. PRE-CONDIÇÃO: o
  -- véu e as peças fixas já pertencem ao leiaute manual. EFFEITOS: actualiza a
  -- janela, as grandezas do trilho e as posições; não altera estado do jogo.
  -- FALHA: geometria sem grandeza positiva é ignorada, conservando a última
  -- configuração sã. A recomposição inteira evita coordenadas de outro modo.
  local function recompor_geometria()
    local nova = s.geometry
    if not nova or nova.width <= 0 or nova.height <= 0 then return end
    geo, W, H = nova, nova.width, nova.height
    FOCUS_Y, SPREAD_BELOW, SPREAD_ABOVE = H * 0.42, H * 0.46, H * 0.17
    overlay.x, overlay.y = geo.x, geo.y
    overlay.width, overlay.height = W, H
    veil_memo = nil
    deck_layout:move_widget(dots_widget, { x = W - dpi(34), y = H / 2 - (N * dpi(26)) / 2 })
    deck_layout:move_widget(wordmark_block, { x = dpi(28), y = dpi(18) })
    deck_layout:move_widget(hint_block, { x = W / 2 - dpi(180), y = H - dpi(46) })
    apply_positions()
    bg_widget:emit_signal("widget::redraw_needed")
  end
  s:connect_signal("property::geometry", recompor_geometria)

  -- ════════════════════════════════════════════════════════════════════════
  --   CAPÍTULO 5 — DOS RELÓGIOS (o do mostrador e o do despertador)
  -- ════════════════════════════════════════════════════════════════════════
  -- 2 s: o repinte é de REGIÃO (só as caixas de texto mudadas), não do véu
  -- inteiro — o damage-tracking do wibox confina o custo. O minuto vira em dia.
  local clock_timer = gears.timer {
    timeout  = 2,
    callback = function()
      refresh_clock()
      refresh_alarms()
    end,
  }

  local function show()
    if overlay.visible then return end
    rollover_if_needed()
    ensure_gif()
    gif_start()
    refresh_all()
    apply_positions()
    if not clock_timer.started then clock_timer:start() end
    overlay.visible = true
    if s.vis_window then s.vis_window:start() end
  end

  local function hide()
    if not overlay.visible then return end
    if s.vis_window then s.vis_window:stop() end
    overlay.visible = false
    gif_stop()
    if clock_timer.started then clock_timer:stop() end
    if anim_timer and anim_timer.started then anim_timer:stop() end
    descongelar_cartas()
    pos = target -- assenta-se o baralho; ao voltar, já está no logar
  end

  -- O DESPERTADOR (30 s, SEMPRE vivo — alarme sôa em qualquer tag). Também
  -- vigia o virar do dia, para que as missões renasçam à meia-noite.
  local alarm_timer = gears.timer {
    timeout   = 30,
    autostart = true,
    callback  = function()
      if rollover_if_needed() and overlay.visible then refresh_all() end
      local disparos = agenda_alarm.verificar(DATA.quests, state, os.date("%H:%M"))
      if #disparos > 0 then save_state() end
      for _, missao in ipairs(disparos) do
        toast("⏰ HORA DA MISSÃO — " .. missao.time,
          missao.name .. "  (+" .. missao.xp .. " XP à espera)", true, ALARM_SOUND)
      end
    end,
  }

  -- ════════════════════════════════════════════════════════════════════════
  --   CAPÍTULO 6 — DO VÍNCULO À TAG (só a GLOBAL AGENDA ergue o véu)
  -- ════════════════════════════════════════════════════════════════════════
  -- O véu manifesta-se quando QUALQUER tag eleita d'este écran se chama
  -- TAG_NAME; esconde-se nas demais — e o resto do systema fica tal e qual
  -- (as outras áreas de trabalho nada sabem d'este organismo).
  local function sync_visibility()
    local on = false
    for _, t in ipairs(s.selected_tags or {}) do
      if t.name == TAG_NAME then on = true break end
    end
    if on then show() else hide() end
  end

  local function ao_seleccionar_tag(t)
    if t.screen == s then sync_visibility() end
  end
  tag.connect_signal("property::selected", ao_seleccionar_tag)
  -- O rename também conta (a tag pode ser rebaptizada pelo tag_menu).
  local function ao_renomear_tag(t)
    if t.screen == s then sync_visibility() end
  end
  tag.connect_signal("property::name", ao_renomear_tag)

  -- Ao arranque, as tags já nasceram eleitas ANTES d'este manuscripto: espia-se
  -- uma vez, deferido, para que o resto da composição assente primeiro.
  gears.timer.delayed_call(sync_visibility)

  -- ════════════════════════════════════════════════════════════════════════
  --   CAPÍTULO 7 — DA CLAUSURA (nenhuma janella habita a GLOBAL AGENDA)
  -- ════════════════════════════════════════════════════════════════════════
  -- Decreto do operador: a primeira área é CLAUSTRO — écran-agenda puro, sem
  -- janella de programma alguma. Todo cliente que alli aporte (spawn, restore,
  -- Super+Shift+1, arrasto) é TRANSLADADO de pronto ao primeiro refúgio: a
  -- primeira tag d'este écran que NÃO seja a agenda (DESENVOLVIMENTO, ao
  -- arranque); em falta de todas, forja-se uma "DESENVOLVIMENTO" nova. Se o
  -- operador contemplava a agenda, a vista SEGUE o cliente — quem lança um
  -- programma quer vê-lo, e a agenda fica para trás, intacta.
  -- GUARDAS: (a) delayed_call, contra a reentrância do manage; (b) o signal
  -- torna a disparar para a tag-refúgio, cujo nome difere -> retorna cedo;
  -- (c) clientes sticky ficam (moram em toda tag por natureza, retagar é vão).
  local function ao_receber_cliente(t, c)
    if t.screen ~= s or t.name ~= TAG_NAME then return end
    if c.sticky then return end
    -- (d) A VIS é a ÚNICA moradora legítima d'este claustro. Ella não é figura
    -- pintada por esta Casa, mas programma vivo em janella própria (vide
    -- src/organisms/vis_window.lua), e o balcão a encaixa na zona do retrato.
    -- Expulsá-la seria expulsar a personagem do seu próprio bar. — Braga Us.
    if s.vis_window and s.vis_window:e_a_vis(c) then return end
    gears.timer.delayed_call(function()
      if not c.valid then return end
      -- ainda mora na agenda? (pode já ter sido movido n'este meio tempo)
      local still = false
      for _, ct in ipairs(c:tags()) do
        if ct == t then still = true break end
      end
      if not still then return end
      local refuge
      for _, tt in ipairs(s.tags) do
        if tt.name ~= TAG_NAME then refuge = tt break end
      end
      refuge = refuge or awful.tag.add("DESENVOLVIMENTO", {
        screen = s,
        layout = awful.layout.layouts[1] or awful.layout.suit.tile,
      })
      c:move_to_tag(refuge)
      if t.selected then refuge:view_only() end
    end)
  end
  tag.connect_signal("tagged", ao_receber_cliente)

  local api = {
    overlay = overlay,
    show    = show,
    hide    = hide,
    -- ── API do GAME MODE (vide src/organisms/game_mode.lua) ────────────────
    -- on_progress REPETE o estado em vôo ao registrar: fecha a corrida do
    -- arranque, em que ensure_gif dispara (delayed_call da agenda) ANTES de o
    -- game_mode se inscrever — nenhum evento de progresso se perde.
    on_progress = function(fn)
      progress_cb = fn
      if gif_requested and not gif_ready then
        fn(gif_done, gif_total, "A DECODIFICAR A CIDADE")
      end
    end,
    is_ready       = function() return gif_ready end,
    is_presentable = function() return gif_presentable end,
    release_frames = release_frames,
    -- A roda sobre as superfícies do game mode (barra do topo, deck de
    -- telemetria) também navega o baralho — o véu não recebe o evento alli.
    deck_step = function() end,
    deck_home = function() end,
    deck_is_animating = function() return false end,
    quality_mode = function() return modo_de_qualidade end,
    performance_snapshot = function()
      local retrato = governador:retrato()
      retrato.quadros_gif = #gif_surfaces
      retrato.carga_feita = gif_done
      retrato.carga_total = gif_total
      retrato.animando = anim_timer ~= nil and anim_timer.started
      return retrato
    end,
  }
  function api:destroy()
    hide()
    if remover_estado_vis then remover_estado_vis(); remover_estado_vis = nil end
    if remover_progresso_vis then remover_progresso_vis(); remover_progresso_vis = nil end
    if alarm_timer.started then alarm_timer:stop() end
    s:disconnect_signal("property::geometry", recompor_geometria)
    tag.disconnect_signal("property::selected", ao_seleccionar_tag)
    tag.disconnect_signal("property::name", ao_renomear_tag)
    tag.disconnect_signal("tagged", ao_receber_cliente)
    progress_cb = nil
    overlay.visible = false
    release_frames()
  end
  return api
end
-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
