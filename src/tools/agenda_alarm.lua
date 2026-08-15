local M = {}

function M.verificar(missoes, estado, hora_actual)
  local disparos = {}
  for _, missao in ipairs(missoes) do
    if missao.time == hora_actual
      and estado.alarms_on[missao.id] ~= false
      and not estado.alarm_fired[missao.id]
      and not estado.quests_done[missao.id] then
      estado.alarm_fired[missao.id] = true
      disparos[#disparos + 1] = missao
    end
  end
  return disparos
end

return M
