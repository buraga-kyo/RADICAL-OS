-- Colhe, sem bloquear o laço do AwesomeWM, a cauda do arranque da VIS.

local awful = require("awful")
local gears = require("gears")
local progresso = require("src.tools.progresso_vis")

return function(opcoes)
  opcoes = opcoes or {}
  local api = { percentual = 2, fase = "SOLICITANDO PROCESSO", texto = "" }
  local activo, consulta_em_curso = false, false
  local inicio, ultimo_avanco, ultima_cauda = 0, 0, ""
  local fase_real = api.fase

  -- § Publica uma cópia finita do estado; o receptor não pode alterar o
  -- observador. O tempo decorre do relógio monotónico provido por gears.
  local function publicar()
    if opcoes.ao_mudar then opcoes.ao_mudar {
      percentual = api.percentual, fase = api.fase, texto = api.texto,
      segundos = math.max(0, math.floor(gears.timer.seconds() - inicio)),
    } end
  end

  -- § Solicita a cauda por processo filho; jamais lê disco no fio principal.
  -- Consultas sobrepostas são recusadas, conservando uso limitado de recursos.
  local function colher()
    if not activo or consulta_em_curso then return end
    consulta_em_curso = true
    local comando = string.format("tail -n 12 %q 2>/dev/null", opcoes.arquivo)
    awful.spawn.easy_async_with_shell(comando, function(saida)
      consulta_em_curso = false
      if not activo then return end
      local anterior = api.percentual
      api.percentual, fase_real = progresso.avaliar(
        saida, api.percentual, fase_real)
      local agora = gears.timer.seconds()
      if saida ~= ultima_cauda or api.percentual > anterior then
        ultima_cauda, ultimo_avanco = saida, agora
      end
      api.fase = (agora - ultimo_avanco >= (opcoes.limite_trava or 25))
        and "POSSÍVEL TRAVA" or fase_real
      api.texto = progresso.resumir(saida, 7)
      publicar()
    end)
  end

  local relogio = gears.timer { timeout = 0.8, callback = colher }
  function api:iniciar()
    self.percentual, self.fase, self.texto = 2, "SOLICITANDO PROCESSO", ""
    inicio, activo = gears.timer.seconds(), true
    ultimo_avanco, ultima_cauda, fase_real = inicio, "", self.fase
    publicar(); colher(); relogio:start()
  end
  function api:concluir()
    activo, self.percentual, self.fase = false, 100, "VIS PRONTA"
    relogio:stop(); publicar()
  end
  function api:parar() activo = false; relogio:stop() end
  return api
end
