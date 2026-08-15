-- Leitor mínimo da telemetria exposta pelo núcleo em /proc.
-- Mantém accesso a ficheiros fóra do organismo que apenas apresenta os dados.

local M = {}

-- Lê integralmente um pseudo-ficheiro pequeno. O domínio são caminhos fixos
-- escolhidos por este módulo; a falha produz cadeia vazia e nunca interrompe
-- a interface. O fecho immediato conserva finito o número de descritores.
local function ler(caminho)
  local ficheiro = io.open(caminho, "r")
  if not ficheiro then return "" end
  local conteudo = ficheiro:read("*a") or ""
  ficheiro:close()
  return conteudo
end

-- Colhe CPU, memória e rede no mesmo giro do laço. Não cria processo, não
-- conserva estado e devolve textos crus para que o consumidor governe deltas
-- e fórmulas. Os três pseudo-ficheiros residem em memória do núcleo.
function M.amostrar()
  local estado = ler("/proc/stat")
  local cpu = estado:match("([^\n]+)") or ""
  return cpu, ler("/proc/meminfo"), ler("/proc/net/dev")
end

return M
