-- Interpreta marcos reaes do registro de arranque da VIS.

local M = {}

local MARCOS = {
  { "vite v", 10, "PREPARANDO COMPILADOR" },
  { "electron main process built successfully", 35, "NÚCLEO COMPILADO" },
  { "electron preload scripts built successfully", 50, "PONTE COMPILADA" },
  { "dev server running for the electron renderer", 65, "INTERFACE SERVIDA" },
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

return M
