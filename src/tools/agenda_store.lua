local serializador = require("src.tools.lua_serializer")
local ficheiro_atomico = require("src.tools.atomic_file")

local M = {}

function M.novo_estado(dia)
  return {
    _schema = 1, day = dia, xp = 0, spent = 0,
    quests_done = {}, alarm_fired = {}, alarms_on = {},
    habits = {}, owned = {},
  }
end

local function carregar_tabela(caminho)
  local trecho = loadfile(caminho, "t", {})
  if not trecho then return nil end
  local passou, valor = pcall(trecho)
  if not passou or type(valor) ~= "table" then return nil end
  return valor
end

local function compativel(estado, padrao)
  if not estado then return false end
  for chave, valor in pairs(padrao) do
    if estado[chave] ~= nil and type(estado[chave]) ~= type(valor) then
      return false
    end
  end
  return true
end

function M.carregar(caminho, padrao)
  local estado = carregar_tabela(caminho)
  if not compativel(estado, padrao) then
    estado = carregar_tabela(caminho .. ".bak")
  end
  if not compativel(estado, padrao) then estado = nil end
  if not estado then return padrao end
  for chave, valor in pairs(padrao) do
    if estado[chave] == nil then estado[chave] = valor end
  end
  return estado
end

function M.salvar(caminho, estado)
  local anterior
  local existente = io.open(caminho, "r")
  if existente then
    anterior = existente:read("*a")
    existente:close()
  end
  if anterior and anterior ~= "" then
    local guardou, erro = ficheiro_atomico.escrever(caminho .. ".bak", anterior)
    if not guardou then return false, erro end
  end
  local conteudo = "-- Estado runtime da GLOBAL AGENDA; não editar á mão.\n"
    .. "return " .. serializador.serializar(estado) .. "\n"
  return ficheiro_atomico.escrever(caminho, conteudo)
end

return M
