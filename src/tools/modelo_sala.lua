-- Adaptador de estado: converte dados do domínio no modelo presentacional.

local M = {}


-- § Forma somente cadeias e linhas; nenhuma peça visual ou entrada e saída
-- pertence a esta transformação, que poderá depois receber o fold do ledger.
function M.formar(estado, dados, regras)
  local moedas = regras.moedas(estado.xp, estado.spent)
  local hoje = os.date("%d/%m/%Y")
  local modelo = {
    data = hoje,
    humor = "NEUTRA",
    estado_da_vis = "TEXTO LOCAL",
    cronometro = "25:00",
    capital = {
      { texto = "MOEDAS", detalhe = tostring(moedas) },
      { texto = "XP CANÔNICO", detalhe = tostring(math.floor(estado.xp)) },
    },
    recuperacao = {
      { texto = "CONTADOR PRIVADO", detalhe = "H PARA OCULTAR" },
    },
    aniversario = {
      { texto = "NASCIMENTO", detalhe = "17/07/1997" },
    },
    calendario = {
      { texto = "HOJE", detalhe = hoje },
    },
    contrato = {}, preparo = {}, dialogo = {}, frentes = {}, diario = {},
  }
  for indice = 1, math.min(3, #(dados.quests or {})) do
    local missao = dados.quests[indice]
    modelo.contrato[#modelo.contrato + 1] = {
      texto = (estado.quests_done[missao.id] and "▣ " or "▢ ") .. missao.name,
      detalhe = missao.time,
    }
  end
  local proxima = regras.proxima_missao(dados.quests or {})
  modelo.preparo = {{ texto = proxima and proxima.name or "BRIEFING PENDENTE",
                      detalhe = proxima and proxima.time or "--:--" }}
  modelo.dialogo = {{ texto = "VIS ▸", detalhe = "BRIEFING INICIAL PENDENTE" }}
  for _, habito in ipairs(dados.habits or {}) do
    modelo.frentes[#modelo.frentes + 1] = { texto = habito.name, detalhe = "0" }
  end
  modelo.diario = {{ texto = "ESTADO LOCAL", detalhe = math.floor(estado.xp) .. " XP" }}
  return modelo
end

return M
