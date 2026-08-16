-- Tokens geométricos da maquete VALHALLA, em pixels de arte.
-- A escala única converte o plano 860×329 no vão 3440×1316 da tela-alvo.

local M = {
  largura_da_arte = 860,
  altura_da_arte = 329,
  topo_do_palco = 56,
  zonas = {
    capital = { x = 4, y = 4, w = 208, h = 44 },
    recuperacao = { x = 4, y = 52, w = 208, h = 24 },
    aniversario = { x = 4, y = 79, w = 208, h = 24 },
    calendario = { x = 4, y = 106, w = 208, h = 24 },
    contrato = { x = 4, y = 134, w = 208, h = 143 },
    retrato = { x = 216, y = 4, w = 144, h = 185 },
    preparo = { x = 364, y = 4, w = 256, h = 185 },
    dialogo = { x = 216, y = 193, w = 404, h = 84 },
    placa = { x = 220, y = 181, w = 60, h = 11 },
    balcao = { x = 624, y = 4, w = 232, h = 273 },
    diario = { x = 4, y = 281, w = 852, h = 44 },
  },
}


-- § Converte uma zona imutável ao espaço physico. A escala provém da largura
-- real; como o alvo é único, a altura resultante coincide exactamente por razão.
function M.resolver(nome, largura)
  local origem = assert(M.zonas[nome], "zona VALHALLA desconhecida")
  local escala = largura / M.largura_da_arte
  return {
    x = math.floor(origem.x * escala + 0.5),
    y = math.floor(origem.y * escala + 0.5),
    width = math.floor(origem.w * escala + 0.5),
    height = math.floor(origem.h * escala + 0.5),
  }
end

return M
