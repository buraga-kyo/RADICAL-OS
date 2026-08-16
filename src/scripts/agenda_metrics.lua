-- Consulta para `awesome-client < src/scripts/agenda_metrics.lua`.

local principal = screen.primary
local agenda = principal and principal.global_agenda
if not agenda or not agenda.performance_snapshot then
  return "GLOBAL AGENDA indisponível"
end

local r = agenda.performance_snapshot()
return string.format(
  "modo=%d p95=%.3f janelas=%d gif=%d carga=%d/%d animando=%s",
  r.modo or 0,
  r.p95 or 0,
  r.janelas or 0,
  r.quadros_gif or 0,
  r.carga_feita or 0,
  r.carga_total or 0,
  tostring(r.animando)
)
