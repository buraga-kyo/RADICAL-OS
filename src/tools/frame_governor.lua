local M = {}

function M.novo(opcoes)
  opcoes = opcoes or {}
  local janela = math.max(10, tonumber(opcoes.janela) or 30)
  local limite_alto = tonumber(opcoes.limite_alto) or 1.5
  local limite_baixo = tonumber(opcoes.limite_baixo) or 1.15
  local modo, amostras, ruins, boas = 1, {}, 0, 0
  local ultimo_p95, janelas = 0, 0
  local mudou = opcoes.ao_mudar

  local api = {}
  function api:observar(real, previsto)
    if not real or not previsto or previsto <= 0 then return modo end
    amostras[#amostras + 1] = real / previsto
    if #amostras < janela then return modo end
    table.sort(amostras)
    local p95 = amostras[math.ceil(#amostras * 0.95)]
    ultimo_p95, janelas = p95, janelas + 1
    amostras = {}
    ruins = p95 > limite_alto and ruins + 1 or 0
    boas = p95 < limite_baixo and boas + 1 or 0
    local anterior = modo
    if ruins >= 2 and modo < 3 then modo, ruins, boas = modo + 1, 0, 0 end
    if boas >= 10 and modo > 1 then modo, ruins, boas = modo - 1, 0, 0 end
    if modo ~= anterior and mudou then mudou(modo, p95) end
    return modo
  end

  function api:modo() return modo end
  function api:retrato()
    return { modo = modo, p95 = ultimo_p95, janelas = janelas }
  end
  return api
end

return M
