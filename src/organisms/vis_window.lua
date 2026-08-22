-- ══════════════════════════════════════════════════════════════════════════
--   TRACTADO DA JANELLA DA VIS — src/organisms/vis_window.lua
--
--   A VIS não é figura pintada por esta Casa: é PROGRAMMA VIVO (o AIRI,
--   bifurcado e rebaptizado), que corre em processo próprio e se apresenta
--   n'uma janella de Electron transparente e sem moldura. Compete a este
--   manuscripto encaixá-la no balcão da GLOBAL AGENDA como se parte d'elle
--   fôsse — e não como aplicativo que por acaso alli pousou.
--
--   § I. DO ENCAIXE. A janella é cliente verdadeiro do gerenciador. Ora, a tag
--   da agenda é CLAUSTRO SEM JANELLAS (vide o CAPÍTULO DA CLAUSURA em
--   global_agenda.lua): todo cliente que alli aporte é transladado para outra
--   área. A VIS é a única excepção, e a excepção declara-se AQUI — o claustro
--   consulta `api:e_a_vis(c)` antes de expulsar quem quer que seja.
--
--   § II. DA GEOMETRIA. Não se deixa ao acaso nem ao utente: a cada exhibição,
--   e a cada mudança de geometria do écran, a janella é reposta no rectângulo
--   que o balcão lhe reserva (a zona do retrato). Sem moldura, sem barra de
--   título, fóra da lista de tarefas, e NÃO fluctuante-arrastável por descuido.
--
--   § III. DO CUSTO. Fóra da tag, a janella occulta-se (`c.hidden = true`). O
--   Electron suspende a pintura de janella occulta, donde o invariante de CPU
--   zero se conserva sem que se mate o processo — e sem que a personagem perca
--   a memória da conversa ao voltar-se á tag.
--
--   § IV. DO ARRANQUE. `api:ensure_running()` só invoca o programma se não
--   houver cliente nem processo (verificação por `pgrep`, assynchrona como
--   manda a Casa). Jámais se invoca duas vezes: duas VIS seria uma alucinação
--   a mais do que o systema comporta.
--
--   Assignatura: return function(s, opts) -> api
--     opts.classes  = { "VIS", ... }   -- WM_CLASS/instance que a identificam
--     opts.cmd      = "…"              -- linha de commando que a ergue
--     opts.geometry = function() -> { x=, y=, width=, height= }
--     opts.marca    = "…"              -- padrão para o pgrep (dflt: opts.cmd)
-- ══════════════════════════════════════════════════════════════════════════

local awful = require("awful")
local gears = require("gears")
local criar_observador = require("src.tools.observador_arranque_vis")

-- Funcção auxiliar de Braga Us: verdadeiro se a cadeia `s` casa, sem distinguir
-- caixa, com qualquer dos padrões do rol. Domínio: cadeia (ou nada) e rol de
-- padrões. Contra-domínio: booleano. Isenta de effeito.
local function casa_alguma(cadeia, padroes)
  if not cadeia then return false end
  local alvo = cadeia:lower()
  for _, padrao in ipairs(padroes) do
    if alvo:find(padrao:lower(), 1, true) then return true end
  end
  return false
end

return function(s, opts)
  opts = opts or {}
  local CLASSES = opts.classes or { "VIS" }
  local CMD     = opts.cmd
  local MARCA   = opts.marca or CMD
  local MARCA_PGREP = MARCA and MARCA:gsub("([%w])", "[%1]", 1)
  local geometria = opts.geometry or function()
    local g = s.geometry
    return { x = g.x, y = g.y, width = g.width, height = g.height }
  end

  local api = {}
  local cliente          -- o cliente vivo da VIS, se já apareceu
  local visivel = false  -- se o balcão está á vista (rege occultação)
  local a_erguer = false -- guarda contra invocação dupla durante o arranque
  local a_encerrar = false
  local pid_do_grupo
  local estado = "DESLIGADA"
  local ouvintes_estado = {}
  local ouvintes_progresso = {}
  local ultimo_progresso = { percentual = 0, fase = "DESLIGADA", texto = "", segundos = 0 }
  local observador = criar_observador {
    arquivo = assert(opts.arquivo_log, "registro de arranque da VIS ausente"),
    ao_mudar = function(dado)
      ultimo_progresso = dado
      for _, ouvir in ipairs(ouvintes_progresso) do ouvir(dado) end
    end,
  }

  -- Encerra somente a sessão criada para a VIS. TERM concede dous segundos
  -- para o Electron gravar seu estado; KILL alcança filhos que não cooperem.
  local function encerrar_grupo(grupo)
    grupo = tonumber(grupo)
    if not grupo or grupo < 2 or a_encerrar then return end
    a_encerrar, a_erguer = true, false
    local ordem = string.format(
      "kill -TERM -- -%d 2>/dev/null; for n in 1 2 3 4; do "
      .. "kill -0 -- -%d 2>/dev/null || exit 0; sleep .5; done; "
      .. "kill -KILL -- -%d 2>/dev/null || true", grupo, grupo, grupo)
    awful.spawn.easy_async_with_shell(ordem, function()
      a_encerrar, pid_do_grupo = false, nil
      if visivel then api:ensure_running() end
    end)
  end

  -- Descobre o grupo pelo cliente adoptado após recarga do Awesome; em arranque
  -- normal o próprio PID retornado pelo lançador já é o chefe da sessão.
  local function encerrar(c)
    if pid_do_grupo then encerrar_grupo(pid_do_grupo); return end
    if not (c and c.valid and c.pid) then return end
    awful.spawn.easy_async({ "ps", "-o", "pgid=", "-p", tostring(c.pid) },
      function(saida) encerrar_grupo(saida:match("%d+")) end)
  end

  local function mudar_estado(novo)
    if estado == novo then return end
    estado = novo
    for _, ouvir in ipairs(ouvintes_estado) do ouvir(novo) end
  end

  -- Predicado público — o claustro o consulta antes de expulsar um cliente.
  function api:e_a_vis(c)
    if not c or not c.valid then return false end
    return casa_alguma(c.class, CLASSES) or casa_alguma(c.instance, CLASSES)
  end

  -- Repõe a janella no rectângulo que o balcão lhe reserva. Chama-se a cada
  -- exhibição e a cada mudança de geometria do écran — nunca em laço de desenho.
  local function assentar(c)
    if not (c and c.valid) then return end
    local g = geometria()
    c.floating       = true
    c.ontop          = false
    c.below          = false      -- acima do véu (type=desktop), abaixo das barras
    c.sticky         = false
    c.border_width   = 0
    c.skip_taskbar   = true
    c.focusable      = false      -- não rouba o fóco do teclado do balcão
    c.size_hints_honor = false    -- o Electron pede medidas; aqui quem manda é o balcão
    c:geometry(g)
  end
  api.assentar = function(_, c) assentar(c or cliente) end

  -- Adopta um cliente recém-chegado: prende-o á tag da agenda, assenta-o e
  -- occulta-o se o balcão não estiver á vista.
  local function adoptar(c)
    cliente = c
    a_erguer = false
    local tag_agenda = opts.tag and opts.tag() or nil
    if tag_agenda then c:tags({ tag_agenda }) end
    assentar(c)
    c.hidden = not visivel
    if visivel then observador:concluir() else observador:parar() end
    mudar_estado(visivel and "PRONTA" or "DESLIGADA")
    c:connect_signal("unmanage", function()
      if cliente == c then
        cliente = nil
        mudar_estado(visivel and "ERRO" or "DESLIGADA")
      end
    end)
  end

  local function ao_gerir(c)
    if api:e_a_vis(c) then
      -- o `manage` corre a meio da adopção do cliente pelo awesome; adia-se um
      -- tique para que taboas e tags já estejam coherentes (mesmo acautelamento
      -- do claustro em global_agenda.lua).
      gears.timer.delayed_call(function() if c.valid then adoptar(c) end end)
    end
  end
  client.connect_signal("manage", ao_gerir)

  -- Colhe cliente que já exista (recarga do awesome não mata o Electron).
  for _, c in ipairs(client.get()) do
    if api:e_a_vis(c) then adoptar(c) break end
  end

  function api:client() return (cliente and cliente.valid) and cliente or nil end
  function api:state() return estado end
  function api:on_state(ouvir)
    if type(ouvir) ~= "function" then return end
    ouvintes_estado[#ouvintes_estado + 1] = ouvir
    ouvir(estado)
    return function()
      for indice, atual in ipairs(ouvintes_estado) do
        if atual == ouvir then table.remove(ouvintes_estado, indice); return end
      end
    end
  end

  -- § Inscreve um ouvinte e entrega-lhe immediatamente o último retrato, de
  -- sorte que a sala tardia não espere novo evento. Retorna o desligador exacto.
  function api:on_progress(ouvir)
    if type(ouvir) ~= "function" then return end
    ouvintes_progresso[#ouvintes_progresso + 1] = ouvir
    ouvir(ultimo_progresso)
    return function()
      for indice, atual in ipairs(ouvintes_progresso) do
        if atual == ouvir then table.remove(ouvintes_progresso, indice); return end
      end
    end
  end

  -- Ergue o programma sómente se não houver cliente nem processo. A prova de
  -- existência faz-se por `pgrep -f`, assynchrona — jámais io.popen.
  function api:ensure_running()
    if self:client() or a_erguer or not CMD then return end
    a_erguer = true
    awful.spawn.easy_async_with_shell(
      string.format("pgrep -f %q >/dev/null 2>&1 && echo viva || echo morta", MARCA_PGREP),
      function(saida)
        if saida:find("morta") then
          local arranque = string.format("(%s) > %q 2>&1", CMD, opts.arquivo_log)
          pid_do_grupo = awful.spawn.with_shell(arranque)
        else
          a_erguer = false
          gears.timer.start_new(1, function()
            if visivel and not api:client() then api:ensure_running() end
            return false
          end)
        end
      end)
  end

  function api:start()
    visivel = true
    mudar_estado("CARREGANDO")
    observador:iniciar()
    if a_encerrar then return end
    self:ensure_running()
    local c = self:client()
    if c then
      c.hidden = false; assentar(c); observador:concluir(); mudar_estado("PRONTA")
    end
  end

  function api:stop()
    visivel = false
    mudar_estado("DESLIGADA")
    observador:parar()
    local c = self:client()
    if c then c.hidden = true end
    encerrar(c)
  end

  local function ao_mudar_geometria() if visivel then assentar(cliente) end end
  s:connect_signal("property::geometry", ao_mudar_geometria)

  function api:destroy()
    self:stop()
    client.disconnect_signal("manage", ao_gerir)
    s:disconnect_signal("property::geometry", ao_mudar_geometria)
    ouvintes_estado = {}
    ouvintes_progresso = {}
    cliente = nil
  end

  return api
end

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
