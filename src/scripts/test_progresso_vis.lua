local progresso = require("src.tools.progresso_vis")

local function igual(recebido, esperado, nome)
  assert(recebido == esperado,
    string.format("%s: esperado %s, recebido %s", nome, esperado, recebido))
end

local porcento, fase, texto = progresso.avaliar(
  "\27[34mvite v8\27[0m\r\nelectron main process built successfully")
igual(porcento, 35, "maior marco")
igual(fase, "NÚCLEO COMPILADO", "fase compilada")
igual(texto:find("\27", 1, true), nil, "côr removida")

porcento, fase = progresso.avaliar("ruído sem marco", porcento, fase)
igual(porcento, 35, "percentual monotónico")
igual(fase, "NÚCLEO COMPILADO", "fase conservada")

porcento, fase = progresso.avaliar("RUNNING", porcento, fase)
igual(porcento, 96, "serviços promptos")
igual(fase, "SERVIÇOS PRONTOS", "fase final observável")

texto = progresso.resumir("/home/bragaus/a\nAuthorization: Bearer abc\nfinal", 2)
igual(texto, "[LINHA SENSÍVEL PROTEGIDA]\nfinal", "segredo protegido")

porcento, fase = progresso.avaliar("[VIS-CACHE] CACHE VALIDADO", 2)
igual(porcento, 68, "cache comprovado")
igual(fase, "CACHE VALIDADO", "fase do cache")

print("Marcos de arranque da VIS comprovados.")
