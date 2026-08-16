-- Modelo curto do histórico visível; independente do histórico enviado ao LLM.

return function(widget, limite)
  local api = { linhas = {} }
  limite = limite or 4

  local function renderizar()
    local saida = {}
    for _, linha in ipairs(api.linhas) do
      saida[#saida + 1] = linha.autor .. " ▸ " .. linha.texto
    end
    widget:definir_historico(table.concat(saida, "\n"))
  end

  function api:adicionar(autor, texto)
    self.linhas[#self.linhas + 1] = { autor = autor, texto = texto or "" }
    while #self.linhas > limite do table.remove(self.linhas, 1) end
    renderizar()
  end

  function api:substituir_ultima(texto)
    local ultima = self.linhas[#self.linhas]
    if ultima then ultima.texto = texto or ""; renderizar() end
  end

  return api
end
