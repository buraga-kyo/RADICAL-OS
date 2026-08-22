-- Organismo presentacional da sala VALHALLA; dados entram pelo modelo.

local wibox = require("wibox")
local geometria = require("src.theme.geometria_valhalla")
local painel = require("src.molecules.painel_valhalla")
local lista = require("src.molecules.lista_valhalla")
local observatorio_vis = require("src.molecules.observatorio_vis")


-- § Posiciona uma composição pronta na zona exacta. A função não calcula
-- conteúdo: limita-se à transformação geométrica definida pelos tokens.
local function colocar(plano, componente, zona, largura)
  local caixa = geometria.resolver(zona, largura)
  componente.forced_width = caixa.width
  componente.forced_height = caixa.height
  plano:add_at(componente, caixa)
  return componente
end


-- § Traduz a lista declarativa do modelo na molécula canônica de linhas.
local function corpo(modelo, chave, escala)
  return lista { linhas = modelo[chave] or {}, escala = escala }
end


-- § Compõe organismos menores n'um plano completo. A sala não lê disco, não
-- sonda processos e não governa acções; por isso renderiza igualmente uma prova.
return function(opcoes)
  opcoes = opcoes or {}
  local largura = assert(opcoes.largura, "largura da sala ausente")
  local escala = largura / geometria.largura_da_arte
  local modelo = opcoes.modelo or {}
  local plano = wibox.layout.manual()

  local function adicionar(zona, titulo, chave, direito)
    return colocar(plano, painel {
      titulo = titulo,
      direito = direito,
      corpo = corpo(modelo, chave, escala),
      escala = escala,
    }, zona, largura)
  end

  adicionar("capital", "CAPITAL", "capital", modelo.data)
  adicionar("recuperacao", "APOIO", "recuperacao")
  adicionar("aniversario", "HORIZONTE", "aniversario")
  adicionar("calendario", "CALENDÁRIO", "calendario")
  adicionar("contrato", "CONTRATO DE HOJE", "contrato", modelo.data)

  local observatorio = observatorio_vis { escala = escala }
  local painel_vis = painel {
    titulo = "VIS",
    direito = modelo.humor or "NEUTRA",
    corpo = observatorio,
    escala = escala,
  }
  colocar(plano, painel_vis, "retrato", largura)

  adicionar("preparo", "EM PREPARO", "preparo", modelo.cronometro)
  colocar(plano, painel {
    titulo = "VIS", direito = modelo.estado_da_vis,
    corpo = opcoes.dialogo or corpo(modelo, "dialogo", escala),
    escala = escala,
  }, "dialogo", largura)
  adicionar("balcao", "O BALCÃO", "frentes", "1–7 DOSA")
  adicionar("diario", "DIÁRIO DE BORDO", "diario", "90 DIAS")

  plano._sala_modelo = modelo
  plano._sala_adicionar = adicionar
  plano._sala_definir_estado_vis = function(_, estado)
    painel_vis._painel_direito:set_text(estado or "DESLIGADA")
  end
  plano._sala_atualizar_vis = function(_, dado) observatorio:atualizar(dado) end
  return plano
end
