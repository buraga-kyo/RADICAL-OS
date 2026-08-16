-- ══════════════════════════════════════════════════════════════════════════
--  TRACTADO DA CORRESPONDÊNCIA ENTRE A ÁREA DE TRABALHO E O SEU ÍCO
--  src/tools/tag_icons.lua · da penna do Doutor Braga Us
--
--  Seja dado o nome de uma área de trabalho; compete a esta folha dizer que
--  glypho lhe pertence (do conjuncto icons/svg/). A táboa morava, até hoje,
--  privativa no src/organisms/taglist.lua — o que bastava emquanto uma só
--  fita de abas existia. Ora a barra grande da GLOBAL AGENDA ostenta as MESMAS
--  áreas com os MESMOS ícos, e duas cópias da mesma táboa divergiriam ao
--  primeiro baptismo de tag nova. Extrahe-se, pois, para fonte ÚNICA.
--
--  DOMÍNIO       : o nome da tag (cadeia, ou o nada).
--  CONTRA-DOMÍNIO: o nome do glypho; á falta de correspondente, o "term".
--  INVARIANTE    : funcção PURA — nem lê estado, nem obra effeito. Eleva o
--                  nome a maiúsculas antes de consultar, donde a grafia da
--                  tag não governa o resultado. Q.E.D.
-- ══════════════════════════════════════════════════════════════════════════

local TAG_ICON = {
  ["GLOBAL AGENDA"]   = "internet", -- o GLOBO (decreto do operador)
  ["DESENVOLVIMENTO"] = "term",     -- o TERMINAL (decreto do operador)
  ["PLANO-WEB3"]   = "internet",
  ["VIBE-STUDING"] = "edit",
  ["GHOST-SIGN"]   = "develop",
  ["NEW-ICHIMOKU"] = "media",
  ["NEW"]          = "files",
}

return function(name)
  return (name and TAG_ICON[name:upper()]) or "term"
end

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
