-- Controlador assíncrono do diálogo local; não toca em peças visuais.

local awful = require("awful")
local dkjson = require("dkjson")
local gears = require("gears")

local script = gears.filesystem.get_configuration_dir() .. "src/scripts/vis_dialogue.py"

return function(opcoes)
  opcoes = opcoes or {}
  local api = { ocupado = false, historico = {} }
  local modelo = opcoes.modelo or "deepseek-r1:14b"
  local sistema = opcoes.sistema or table.concat({
    "Você é VIS, assistente textual local da GLOBAL AGENDA.",
    "Use somente factos presentes no CONTEXTO; declare quando faltarem dados.",
    "Você pode propor ações, mas nunca alegue que as executou.",
    "Ações externas, destrutivas ou irreversíveis exigem confirmação explícita.",
    "Responda em português, com clareza e concisão. Áudio está desativado.",
  }, " ")

  local function aparar()
    while #api.historico > 6 do table.remove(api.historico, 1) end
  end

  function api:enviar(texto, contexto, retorno)
    if self.ocupado or not texto:match("%S") then return false end
    self.ocupado = true
    local instrucao = sistema .. "\nCONTEXTO:\n" .. (contexto or "sem factos")
    local argumentos = { "python", script, "--model", modelo,
      "--system", instrucao, "--history", dkjson.encode(self.historico),
      "--prompt", texto }
    awful.spawn.easy_async(argumentos, function(saida, erro)
      self.ocupado = false
      local resposta = dkjson.decode(saida) or { ok = false, erro = erro }
      if resposta.ok then
        self.historico[#self.historico + 1] = { role = "user", content = texto }
        self.historico[#self.historico + 1] = {
          role = "assistant", content = resposta.texto }
        aparar()
      end
      retorno(resposta)
    end)
    return true
  end

  function api:limpar() self.historico = {} end
  return api
end
