local M = {}

local DIAS = { "DOMINGO", "SEGUNDA", "TERÇA", "QUARTA", "QUINTA", "SEXTA", "SÁBADO" }
local MESES = { "JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ" }
local XP_POR_NIVEL = 250
M.XP_POR_NIVEL = XP_POR_NIVEL
local PATENTES = { "NOVATO", "INICIADO", "OPERADOR", "VETERANO", "ELITE", "MESTRE", "LENDA" }

function M.nivel(xp)
  return math.floor(xp / XP_POR_NIVEL) + 1
end

function M.progresso_do_nivel(xp)
  return (xp % XP_POR_NIVEL) / XP_POR_NIVEL
end

function M.patente(xp)
  return PATENTES[math.min(M.nivel(xp), #PATENTES)]
end

function M.moedas(xp, gasto)
  return math.max(0, math.floor(xp) - math.floor(gasto))
end

function M.hoje() return os.date("%Y-%m-%d") end

function M.linha_da_data()
  local data = os.date("*t")
  return string.format("%s · %02d %s %d",
    DIAS[data.wday], data.day, MESES[data.month], data.year)
end

function M.periodo_do_dia()
  local hora = os.date("*t").hour
  if hora >= 5 and hora < 12 then return "☀️ MANHÃ" end
  if hora >= 12 and hora < 18 then return "✅ TARDE" end
  return "🌖 NOITE"
end

function M.proxima_missao(missoes)
  local agora = os.date("*t")
  local minuto_actual = agora.hour * 60 + agora.min
  local melhor, menor_distancia
  for _, missao in ipairs(missoes) do
    local hora, minuto = missao.time:match("^(%d+):(%d+)$")
    local minuto_da_missao = tonumber(hora) * 60 + tonumber(minuto)
    local distancia = (minuto_da_missao - minuto_actual) % 1440
    if distancia > 0 and (not menor_distancia or distancia < menor_distancia) then
      melhor, menor_distancia = missao, distancia
    end
  end
  return melhor, menor_distancia
end

return M
