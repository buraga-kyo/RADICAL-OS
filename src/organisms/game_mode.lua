-- ══════════════════════════════════════════════════════════════════════════
--  src/organisms/game_mode.lua — O ORQUESTRADOR DO GAME MODE
--  Da penna do professor BRAGA US.
--
--  Rege a metamorphose da GLOBAL AGENDA em systema pleno: á eleição da tag,
--  ergue a barra grande do topo (game_topbar), o deck de telemetria do rodapé
--  (game_telemetry) e — havendo trabalho — o écran de carga (game_loader);
--  á sahida, DESLIGA TUDO (zero timers, zero sondas, zero render) e arma o
--  TTL que evicta os quadros do GIF de fundo da agenda.
--
--  POSTULADOS:
--   * CONSTRUCÇÃO PREGUIÇOSA: os três organismos só nascem á PRIMEIRA entrada
--     na tag — a sessão que jamais visita a agenda não paga um wibox sequer.
--   * ORDEM DOS SIGNAES (load-bearing): o organismo da agenda conecta
--     property::selected ANTES d'este (radical_wm/init.lua) — o véu mapeia
--     primeiro, as barras (re-mapeadas por visible=true) pousam POR CIMA da
--     wibar sempre-mapeada, e o loader (ontop) por cima de tudo.
--   * O TTL (game_mode.cache_ttl): single-shot armado á sahida, cancelado á
--     re-entrada; expira -> deps.agenda.release_frames() (os ~85 MiB do GIF).
--     Os quadros do LANÇADOR não se evictam (o lançador é global).
--   * STRUTS: nenhum, nunca (vide game_topbar/game_telemetry).
-- ══════════════════════════════════════════════════════════════════════════

local gears = require("gears")

local GM  = (user_vars and user_vars.game_mode) or {}
local TTL = tonumber(GM.cache_ttl) or 300

return function(s, deps)
  deps = deps or {}
  local agenda   = deps.agenda -- retorno de src.organisms.global_agenda (obrigatório)
  local TAG_NAME = (user_vars.global_agenda and user_vars.global_agenda.tag) or "GLOBAL AGENDA"

  -- ── GUARD DE RELOAD (precedente: control_center s._top_bar) ──────────────
  -- Ao re-carregar o config, a instância anterior soltaria wiboxes fantasmas e
  -- timers órfãos: desliga-se-a por inteiro antes de erguer a nova.
  if s._game_topbar    then s._game_topbar:stop()    end
  if s._game_telemetry then s._game_telemetry:stop() end
  if s._game_loader    then s._game_loader:hide()    end

  local topbar, telemetry, loader -- preguiçosos (1ª entrada)
  local ttl_timer
  local active = false

  local nav = {
    deck_step = agenda and agenda.deck_step,
    deck_home = agenda and agenda.deck_home,
    deck_is_animating = agenda and agenda.deck_is_animating,
    quality_mode = agenda and agenda.quality_mode,
  }

  local function build()
    if topbar then return end
    topbar    = require("src.organisms.game_topbar")(s, nav)
    telemetry = require("src.organisms.game_telemetry")(s, nav)
    loader    = require("src.organisms.game_loader")(s)
    -- refs no écran: (a) GUARD DE RELOAD — a instância anterior deve morrer
    -- antes da nova (vide o guard no topo d'esta fábrica); (b) instrumentação.
    s._game_topbar, s._game_telemetry, s._game_loader = topbar, telemetry, loader
    if agenda and agenda.on_progress then
      -- o hook REPETE o estado em vôo ao registrar (vide global_agenda), donde
      -- nem o progresso do arranque se perde, nem o loader fica órfão de ready.
      agenda.on_progress(function(done, total, stage)
        if loader:is_shown() then
          loader:set_progress(done, total, stage)
          if agenda.is_presentable() then loader:hide() end
        end
      end)
    end
  end

  local function enter()
    if active then return end
    active = true
    if ttl_timer then ttl_timer:stop(); ttl_timer = nil end -- re-entrada < TTL: nada se evicta
    build()
    topbar:start()
    telemetry:start()
    -- o loader SÓ quando ha trabalho (cache frio ou pós-TTL); com os quadros
    -- já residentes a entrada é instantânea, sem écran algum.
    if agenda and agenda.is_presentable and not agenda.is_presentable() then
      loader:show()
    end
  end

  local function exit()
    if not active then return end
    active = false
    if loader then loader:hide() end
    telemetry:stop() -- sondas + laço de render: MORTOS (zero CPU fóra da tag)
    topbar:stop()    -- relógio de 1s: MORTO
    if ttl_timer then ttl_timer:stop() end
    ttl_timer = gears.timer {
      timeout     = TTL,
      single_shot = true,
      autostart   = true,
      callback    = function()
        ttl_timer = nil
        if not active and agenda and agenda.release_frames then
          agenda.release_frames() -- os ~85 MiB do GIF de fundo; o lançador fica
        end
      end,
    }
  end

  -- ── O VÍNCULO Á TAG (espelho fiel do gate da agenda) ──────────────────────
  local function sync()
    local on = false
    for _, t in ipairs(s.selected_tags or {}) do
      if t.name == TAG_NAME then on = true break end
    end
    if on then enter() else exit() end
  end

  local function ao_seleccionar_tag(t)
    if t.screen == s then sync() end
  end
  local function ao_renomear_tag(t)
    if t.screen == s then sync() end
  end
  tag.connect_signal("property::selected", ao_seleccionar_tag)
  tag.connect_signal("property::name", ao_renomear_tag)

  -- Ao arranque a tag 1 já nasceu eleita; espia-se deferido — e DEPOIS da
  -- delayed_call da agenda (enfileirada primeiro em radical_wm/init.lua),
  -- donde o véu mapeia antes das barras. A ordem importa e favorece-nos.
  gears.timer.delayed_call(sync)

  local api = { enter = enter, exit = exit }
  function api:destroy()
    exit()
    if ttl_timer then ttl_timer:stop(); ttl_timer = nil end
    tag.disconnect_signal("property::selected", ao_seleccionar_tag)
    tag.disconnect_signal("property::name", ao_renomear_tag)
    if topbar then topbar:destroy() end
    if telemetry then telemetry:destroy() end
    if loader then loader:destroy() end
  end
  return api
end
-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
