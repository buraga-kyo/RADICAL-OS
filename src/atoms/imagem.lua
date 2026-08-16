-- Átomo de imagem: uma primitiva imagebox configurada somente por propriedades.

local wibox = require("wibox")


-- § A imagem não escolhe ficheiro nem reacção; recebe-os do compositor e
-- limita-se a apresentar o bitmap segundo o contracto de redimensionamento.
local function construir(opcoes)
  opcoes = opcoes or {}
  return wibox.widget {
    image = opcoes.caminho,
    resize = opcoes.redimensionar ~= false,
    horizontal_fit_policy = opcoes.ajuste_horizontal or "fit",
    vertical_fit_policy = opcoes.ajuste_vertical or "fit",
    widget = wibox.widget.imagebox,
  }
end

return setmetatable({}, { __call = function(_, opcoes) return construir(opcoes) end })
