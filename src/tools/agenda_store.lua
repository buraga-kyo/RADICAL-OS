local awful = require("awful")
local gears = require("gears")
local serializador = require("src.tools.lua_serializer")
local ficheiro_atomico = require("src.tools.atomic_file")

local M = {}
local SCRIPT = gears.filesystem.get_configuration_dir() .. "src/scripts/agenda_ledger.py"


-- § O evento atravessa uma fronteira de processo por vector de argumentos;
-- nenhuma interpretação de shell nem escripta synchrona alcança o laço do WM.
function M.appender(evento, ao_terminar)
  assert(type(evento) == "table", "evento deve ser tabela")
  local meta = evento.meta_json or "{}"
  local argumentos = {
    "python3", SCRIPT, "append",
    "--frente", assert(evento.frente, "frente ausente"),
    "--tipo", assert(evento.tipo, "tipo ausente"),
    "--valor", tostring(assert(evento.valor, "valor ausente")),
    "--origem", assert(evento.origem, "origem ausente"),
    "--meta-json", meta,
  }
  awful.spawn.easy_async(argumentos, function(saida, erro, razao, codigo)
    local passou = razao == "exit" and codigo == 0
    if ao_terminar then ao_terminar(passou, passou and saida or erro) end
  end)
end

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
