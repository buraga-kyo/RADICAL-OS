-- Interpreta marcos reaes do registro de arranque da VIS.

local M = {}

local MARCOS = {
  { "[VIS-CACHE] PRIMEIRA CONSTRUÇÃO", 5, "PRIMEIRA CONSTRUÇÃO" },
  { "vite v", 10, "PREPARANDO COMPILADOR" },
  { "electron main process built successfully", 35, "NÚCLEO COMPILADO" },
  { "electron preload scripts built successfully", 50, "PONTE COMPILADA" },
  { "dev server running for the electron renderer", 65, "INTERFACE SERVIDA" },
  { "[VIS-CACHE] CACHE VALIDADO", 68, "CACHE VALIDADO" },
  { "[VIS-CACHE] INICIANDO ARTEFACTO", 72, "INICIANDO ARTEFACTO" },
  { "starting electron app", 72, "ELECTRON INICIADO" },
  { "BEFORE RUN provide: windows:main", 82, "CONSTRUINDO JANELA" },
  { "RUN        provide: windows:main", 92, "JANELA CONSTRUÍDA" },
  { "RUNNING", 96, "SERVIÇOS PRONTOS" },
}

-- § Despoja códigos de côr e movimentos do terminal. O domínio é qualquer
-- cadeia; o contra-domínio é texto plano, limitado depois por quem o exhibe.
function M.limpar(texto)
  texto = (texto or ""):gsub("\27%[[0-9;?]*[ -/]*[@-~]", "")
  return texto:gsub("\r", "")
end

-- § Procura somente marcos attestados no registro. O percentual jamais recua;
-- se nenhum marco novo apparece, conserva-se a estima anterior sem fingir avanço.
function M.avaliar(texto, percentual, fase)
  texto = M.limpar(texto)
  percentual, fase = percentual or 2, fase or "SOLICITANDO PROCESSO"
  for _, marco in ipairs(MARCOS) do
    if texto:find(marco[1], 1, true) and marco[2] > percentual then
      percentual, fase = marco[2], marco[3]
    end
  end
  return percentual, fase, texto
end

-- § Resume o registro para exhibição publica no balcão. Linhas capazes de
-- portar segredo cedem logar a um aviso; caminhos pessoaes perdem o nome do lar.
function M.resumir(texto, limite)
  local linhas = {}
  for linha in M.limpar(texto):gmatch("[^\n]+") do
    local minuscula = linha:lower()
    if minuscula:find("token") or minuscula:find("password")
        or minuscula:find("authorization") or minuscula:find("secret") then
      linha = "[LINHA SENSÍVEL PROTEGIDA]"
    end
    linha = linha:gsub("/home/[^/]+", "~"):sub(1, 92)
    if linha:match("%S") then linhas[#linhas + 1] = linha end
  end
  while #linhas > (limite or 7) do table.remove(linhas, 1) end
  return table.concat(linhas, "\n")
end

return M
