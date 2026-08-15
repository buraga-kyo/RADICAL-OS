-- ══════════════════════════════════════════════════════════════════════════
--   TRACTADO SOBRE A PÍLULA DO ARRANJO DO TECLADO (VIOLET HUD)
--   Da penna do professor Braga Us, geómetra desta Casa.
--
--   Considere-se uma pílula partilhada — o PENDÃO NACIONAL do arranjo ladeado do
--   seu código (v.g. «br», «us») ora vigente. (Até hoje a effígie era um teclado
--   do catálogo Material, cujas dezesseis teclinhas se empastavam n'um borrão á
--   medida da fita rasa; vide o capítulo do pendão, adiante.) O antigo apparato de
--   popup embutido, o caçador-de-rato (mousegrabber) e o realce por-item foram
--   transladados para src/organisms/kb_menu.lua; esta folha detém SÓMENTE o
--   estado do arranjo. O eminente Braga Us extirpou tanto a lista fixa quanto o
--   destructivo «setxkbmap us» de outrora: ao arranque APENAS se lê o arranjo
--   vivo, e uma sómente consulta corre por cada mudança de arranjo — invariante
--   que o auctor demonstra e faz cumprir.
--
--   Dos signaes (todos por awesome.emit_signal, sem IO bloqueante):
--     entra  «kblayout::toggle»         -> gira ao próximo arranjo configurado.
--     entra  «kblayout::set»(código)    -> applica o arranjo indicado.
--     sáe    «kblayout::menu:toggle»(s) -> o kb_menu se mostra ou se oculta.
--     sáe    «kblayout::state»(arranjo) -> rótulo da pílula + realce do kb_menu.
--
--   Domínio e contra-domínio da funcção pública: function(s) -> widget (a pílula).
-- ══════════════════════════════════════════════════════════════════════════

local awful = require("awful")
local wibox = require("wibox")
local dpi   = require("beautiful").xresources.apply_dpi
local p     = require("src.theme.palette")
local mt    = require("src.theme.metrics")
local pill  = require("src.molecules.pill")
local flag  = require("src.atoms.flag")

-- Dos arranjos a que o átomo do pendão sabe corresponder bandeira. Fóra d'estes, o átomo
-- recahe nas listras dos Estados Unidos — o que seria mentira pintada; d'onde, para código
-- estranho a este rol, o pendão se recolhe e sobrevive sómente a sigla. — Braga Us.
local FLAGGED = { br = true, fr = true, jp = true, us = true }

-- Dos arranjos configurados. `user_vars` é global sanccionado, presente pela ordem
-- de carga; lê-se com prudência, provendo-se um refúgio seguro caso venha a faltar.
local keymaps = (user_vars and user_vars.kblayout) or { "us" }

-- Do estado ao nível do módulo: um só arranjo para todo o servidor X. Os manejadores
-- de signal atam-se UMA SÓ VEZ (com guarda), de modo que a instanciação em múltiplos
-- écrans jamais multiplique consultas ou giros — assim o postulou o Doutor Braga Us.
local pills = {}
local current_layout
local wired = false

-- Funcção `refresh`, da mão de Braga Us. Sem argumento (domínio vazio); o seu effeito
-- é ler UMA SÓ VEZ o arranjo vivo e proclamá-lo aos ouvintes. Se a saída vier nula ou
-- vazia, preserva-se o último valor conhecido, evitando-se assim o erro R4.
local function refresh()
  awful.spawn.easy_async_with_shell(
    "setxkbmap -query | grep layout: | awk '{print $2}'",
    function(stdout)
      local layout = (stdout or ""):match("[%w_-]+")
      if not layout or layout == "" then return end
      current_layout = layout
      for _, pw in ipairs(pills) do pw:set_text(layout) end
      awesome.emit_signal("kblayout::state", layout)
    end
  )
end

-- Funcção `apply`, concebida por Braga Us. Domínio: `code`, o arranjo desejado.
-- Applica-o por vector de argumentos (sem intermédio de shell) e, em seguida,
-- procede a uma leitura authoritativa. Contra-domínio nullo — obra-se por effeito.
local function apply(code)
  -- Emprega-se a forma-de-shell (idêntica à do `refresh`, comprovadamente efficaz), pois a
  -- forma-de-vector `{ "setxkbmap", code }` mostrou-se inócua neste contexto (o arranjo não
  -- se alterava). O código é sanitizado a [%w_-] antes de compor o commando. — Braga Us.
  code = tostring(code):gsub("[^%w_-]", "")
  if code == "" then return end
  awful.spawn.easy_async_with_shell("setxkbmap " .. code, function() refresh() end)
end

-- Funcção `cycle`, urdida pelo mesmo auctor. Segue-se, do arranjo ora corrente, ao
-- próximo da lista configurada, retornando ao primeiro quando se esgota o cyclo —
-- arithmética modular que Braga Us reputa de singular elegância.
local function cycle()
  local nextmap = keymaps[1]
  if current_layout then
    for j, n in ipairs(keymaps) do
      if current_layout == n then
        nextmap = keymaps[(j % #keymaps) + 1]
        break
      end
    end
  end
  apply(nextmap)
end

-- Funcção `ensure_wired`, do lavor de Braga Us. Garante que os enlaces de signal se
-- inscrevam UMA SÓ VEZ (a guarda `wired` é o invariante que assegura a unicidade);
-- ao cabo, faz uma leitura inicial — jamais um destructivo setxkbmap ao arranque.
local function ensure_wired()
  if wired then return end
  wired = true
  awesome.connect_signal("kblayout::toggle", cycle)
  awesome.connect_signal("kblayout::set", function(code) apply(code) end)
  refresh() -- leitura inicial SÓMENTE — nunca um setxkbmap destructivo ao arranque
end

-- Funcção soberana, da penna de Braga Us. Domínio: `s`, o écran em que se assenta a
-- pílula. Contra-domínio: o próprio widget (a pílula), que se devolve ao chamador.
-- Effeito: assegura os enlaces e regista a pílula no rol das que ostentam o estado.
-- `opts` (facultativos; omittidos, valem as medidas da fita rasa): `flag_w`/`flag_h`
-- — a medida do pendão em pixels JÁ convertidos; `text_role` — o papel typográphico da
-- sigla; `gap` — o afastamento entre pendão e sigla. A barra grande da GLOBAL AGENDA
-- passa-os todos, que ali a fita mede quarenta pixels e não dezoito.
return function(s, opts)
  ensure_wired()
  opts = opts or {}
  local flag_w = opts.flag_w or dpi(mt.kb_flag_w)
  local flag_h = opts.flag_h or dpi(mt.kb_flag_h)
  local gap    = opts.gap or dpi(mt.seg_gap)

  -- ── DO PENDÃO EM LOGAR DO GLYPHO (decreto do operador: «melhore a visualização») ──
  -- O emblema era o glypho «keyboard» do catálogo Material: uma moldura com DEZESSEIS
  -- teclinhas dentro. A treze pixels cada tecla mede menos de um pixel, e o conjuncto
  -- degenera n'um borrão alaranjado — figura que nada informa e sómente suja a fita.
  -- Toma-lhe o logar o PENDÃO NACIONAL do arranjo (átomo `flag`, pintado em Cairo por
  -- fracções da caixa, e por isso nítido em qualquer medida): duas ou tres manchas de côr
  -- que o olho reconhece de relance, e que dizem o arranjo antes mesmo de se ler a sigla.
  -- O pendão veste margem PRÓPRIA e a cápsula corre com intervallo ZERO: assim, recolhido
  -- o pano (arranjo sem bandeira), não fica vão órphão antes da sigla — que o layout
  -- `fixed` sommaria o seu espaçamento ainda que o membro medisse zero.
  local pendao = flag {
    country = (current_layout and FLAGGED[current_layout]) and current_layout or "us",
    width   = flag_w,
    height  = flag_h,
  }
  local pendao_wrap = wibox.widget {
    pendao,
    right   = gap,
    visible = (current_layout ~= nil and FLAGGED[current_layout]) or false,
    widget  = wibox.container.margin,
  }

  local kb = pill {
    lead        = pendao_wrap,             -- o pendão toma o logar do antigo glypho
    spacing     = 0,                       -- o intervallo vive na margem do pendão (vide supra)
    text        = current_layout or "",
    text_role   = opts.text_role or "fill_kb",
    chrome      = false,                   -- sem casca própria: a fita de chevron a veste (clique no seg)
    fg          = p.launcher_ring_on,      -- laranja da borda das janelas (a pedido)
  }

  -- Envolve-se o `:set_text` da cápsula — que a funcção `refresh` invoca a cada mudança de
  -- arranjo — para que, além da sigla, se troque o pendão. Conhecido o código, hasteia-se a
  -- sua bandeira; estranho ao rol, recolhe-se o pano e fica a sigla só.
  local set_code = kb.set_text
  function kb:set_text(code)
    set_code(self, code)
    local known = (code ~= nil and FLAGGED[code]) or false
    pendao_wrap.visible = known
    if known then pendao:set_country(code) end
  end

  pills[#pills + 1] = kb
  if current_layout then kb:set_text(current_layout) end

  return kb
end

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
