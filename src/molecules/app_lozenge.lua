-- ══════════════════════════════════════════════════════════════════════════════════════
--  TRACTADO DO SEGMENTO DE PROGRAMMA "app_lozenge" — a aba da fita de tarefas do VIOLET HUD
--
--  Seja dada a exigência de exhibir, na fita central e superior do control_center, NÃO MAIS
--  uma grandeza do systema, mas cada PROGRAMMA aberto na tag corrente. Colhe-se por modello,
--  ipsis litteris, a concha powerline do stat_lozenge (§7.2.1) — a seta que aponta à dextra e
--  cujas pontas se enfiam no entalhe da seguinte, de sorte que os segmentos tesselem uma fita
--  contígua (a sobreposição de -12px vive na tasklist, não aqui). Muda-se SÓ o conteúdo:
--    * o ícone deixa de ser um glyph recolorido e passa a ser o ícone REAL do app (cores
--      próprias, SEM recoloração), colhido por Get_icon (o resolvedor canónico) ou, à falta,
--      pela superfície nativa c.icon;
--    * o valor de percentagem dá logar ao NOME do app (c.class, com recúo a c.name / "?").
--
--  DA CONCHA EM DUAS CAMADAS (idêntica ao stat_lozenge): outer na côr da ORLA (glow_soft),
--  recortado à seta; margem embutida de 1.5px que revela a orla por todo o contôrno; inner com
--  o ENCHIMENTO em gradiente vertical (v500→v700→v800), MESMA seta.
--
--  DA FÓRMA, segundo a posição na fita: first=true -> powerline{ flat_left=false } (vértice
--  convexo à esquerda, terminus); demais -> powerline{ socket=true } (entalhe côncavo).
--
--  DOS ESTADOS (precedência _active > _hovered > repouso): repouso e hover permutam SÓ o
--  enchimento violeta; o ACTIVO — que é o cliente em FÓCO — veste o HORIZONTE DO POENTE da
--  aba de área de trabalho eleita: orla glow_ice, enchimento em gradiente horizontal
--  magenta->laranja (data4->data3) e o nome em tinta escura (v975). Uma só lei á vista:
--  o que está eleito arde em poente; o que dorme fica violeta.
--
--  DO CARACTER apresentativo, a tasklist deposita o cliente e o estado de fóco:
--    :set_app(c)       — fixa o ícone (Get_icon->c.icon) e o nome (c.class->c.name->"?"), truncado.
--    :set_active(bool) — acende (fóco) ou apaga o segmento.
--
--  LEMMA DA PRESERVAÇÃO: auto-inscreve `_preserve_colors` e `_preserve_segment`. Q.E.D.
--
--    local app_lozenge = require("src.molecules.app_lozenge")
--    local seg = app_lozenge{ first = true }
--    seg:set_app(some_client)
--    seg:set_active(some_client == client.focus)
-- ══════════════════════════════════════════════════════════════════════════════════════

local awful  = require("awful")
local gears  = require("gears")
local wibox  = require("wibox")
local dpi    = require("beautiful").xresources.apply_dpi
local p      = require("src.theme.palette")
local mt     = require("src.theme.metrics")
local txt    = require("src.atoms.txt")
local shapes = require("src.tools.shapes")
require("src.tools.icon_handler") -- pelo effeito collateral: define o global Get_icon

-- Constantes da concha (mesmas fichas do stat_lozenge, fixadas UMA só vez).
local SEG_H       = dpi(mt.topbar_row_h)      -- altura útil da barra rasa (topbar_h - filete)
local EDGE_REST   = p.glow_soft            -- orla de repouso e de hover
local EDGE_ON     = p.glow_ice             -- orla acesa (fóco) — mesma da aba eleita
local VALUE_REST  = p.v50                  -- côr do nome (o alvo mais cândido da rampa)
local VALUE_ON    = p.v975                 -- tinta ESCURA do nome em fóco (sobre o horizonte claro)
local ICON_SZ     = dpi(mt.topbar_icon)                -- corpo do ícone do app
local NAME_MAX    = 16                     -- limite de caracteres do nome

-- Gradiente vertical (180º) na caixa de 24px — auxiliar de Braga Us.
local function vgrad(stops)
  return gears.color { type = "linear", from = { 0, 0 }, to = { 0, SEG_H }, stops = stops }
end
-- Enchimentos rebaixados UM degrau da rampa (vide stat_lozenge): contraste da tinta.
local FILL_REST  = vgrad { { 0, p.v600 }, { 0.58, p.v800 }, { 1, p.v900 } }
local FILL_HOVER = vgrad { { 0, p.v500 }, { 0.58, p.v700 }, { 1, p.v800 } }

-- ── DO HORIZONTE DO PODENTE NA JANELLA EM FÓCO (decreto do operador) ────────────────────
-- «O widget das janellas abertas ganhe destaque para a que tem fóco; pinte-se do mesmo
-- desenho da área de trabalho em fóco.» Ora a aba de área de trabalho ELEITA (tag_tab,
-- STATES.selected) veste-se do HORIZONTE: gradiente HORIZONTAL magenta (data4) -> laranja
-- (data3), orla glow_ice e tinta escura v975. Adopta-se aqui a mesma tríade, de sorte que
-- á vista se leia UMA só lei: o que está eleito arde em poente, e o que dorme fica violeta.
--
-- LEMMA DA LARGURA DESCONHECIDA. Os enchimentos de repouso correm na VERTICAL, e a altura
-- do segmento é constante (SEG_H), donde se pré-fabricam UMA vez ao carregar-se o módulo.
-- O horizonte, porém, corre na HORIZONTAL, e a largura varia com o nome do programma —
-- não há, pois, padrão que se pré-fabrique. Pinta-se por `bgimage`, que recebe do motor a
-- caixa (w, h) verdadeira; e memoiza-se o padrão pela largura inteira, que os programmas
-- abertos são poucos e os seus nomes estáveis. Q.E.D.
local horizon_memo = {}
local function horizon(w)
  local key = math.floor(w)
  local grad = horizon_memo[key]
  if not grad then
    grad = gears.color {
      type = "linear", from = { 0, 0 }, to = { key, 0 },
      stops = { { 0, p.data4 }, { 1, p.data3 } },
    }
    horizon_memo[key] = grad
  end
  return grad
end

-- Pintor do fóco, ao modo do `paint_fill` da tag_tab. Domínio: o contexto cairo e a caixa
-- (w, h) do enchimento — que é o `inner`, já recuado de 1,5px e recortado á seta pelo seu
-- próprio `shape` (o contentor redirige o desenho a um grupo e o mascara pela fórma, donde
-- este pintor não carece de recortar por si). Effeito: o horizonte, e sobre elle o alvo de
-- topo (uma linha de 1px em glow_ice a 35 centésimos), tal qual a aba eleita o ostenta.
local function paint_focus(_, cr, w, h)
  cr:set_source(horizon(w))
  cr:rectangle(0, 0, w, h)
  cr:fill()
  local hr, hg, hb = p.rgb(p.glow_ice)
  cr:set_source_rgba(hr, hg, hb, 0.35)
  cr:rectangle(0, 0, w, dpi(1))
  cr:fill()
end

-- Abbreviação do nome (padrão do antigo tasklist): nulo/vácuo -> "?"; excedente -> trunca com "...".
-- Invariante: #retorno <= max_len.
local function shorten(text, max_len)
  if not text or text == "" then return "?" end
  if #text <= max_len then return text end
  return text:sub(1, max_len - 3) .. "..."
end

-- Funcção CARDEAL. Domínio: táboa `args` (first, on_click). Contra-domínio: um widget-segmento
-- munido de :set_app e :set_active. Os átomos guardam-se em referências directas; o hover e o
-- toque atam-se UMA só vez na construcção.
local function app_lozenge(args)
  args = args or {}
  local first = args.first and true or false

  -- Fórma da seta: o primeiro segmento leva vértice convexo (terminus); os demais, entalhe socket.
  local arrow = first and shapes.powerline { flat_left = false }
                       or  shapes.powerline { socket = true }

  -- Referências directas (R1): o ícone (imagebox cru, SEM recolorir) e a caixa do nome.
  local icon_box = wibox.widget {
    resize        = true,
    forced_width  = ICON_SZ,
    forced_height = ICON_SZ,
    valign        = "center",   -- centra o ícone na célula (default do imagebox é "top") — alinha com o nome
    widget        = wibox.widget.imagebox,
  }
  local name_box = txt { role = "fill_name", text = "?", valign = "center" }

  -- Conteúdo: ícone de 16px + o nome; intervallo de 5px; guarnição interna esquerda 26 (first)
  -- ou 22, direita 18 — o flanco esquerdo >=22 empurra o conteúdo para além do socket de 12px.
  local content = wibox.widget {
    {
      {
        icon_box,
        name_box,
        spacing = dpi(mt.seg_gap),                                   -- 5
        layout  = wibox.layout.fixed.horizontal,
      },
      valign = "center", halign = "left", widget = wibox.container.place,
    },
    left   = first and dpi(mt.seg_pad_l_first) or dpi(mt.seg_pad_l),  -- 26 / 22
    right  = dpi(mt.seg_pad_r),                                       -- 18
    widget = wibox.container.margin,
  }

  -- ENCHIMENTO interior: gradiente vertical, recortado à seta.
  local inner = wibox.widget {
    content,
    bg     = FILL_REST,
    shape  = arrow,
    widget = wibox.container.background,
  }

  -- Concha EXTERIOR: a orla transparece pela margem embutida de 1.5px. Altura fixa 24px.
  local outer = wibox.widget {
    { inner, margins = dpi(1.5), widget = wibox.container.margin },
    bg            = EDGE_REST,
    shape         = arrow,
    forced_height = SEG_H,
    widget        = wibox.container.background,
  }

  -- Nome corrente do programma, retido para que a mudança de FÓCO lhe possa revirar a tinta
  -- sem que a tasklist torne a depositar o cliente. (O `set_span` do átomo de texto escreve
  -- côr e texto de uma vez; sem esta memória, accender o segmento apagaria o nome.)
  local name_text = "?"
  local function paint_name()
    name_box:set_span(name_text, outer._active and VALUE_ON or VALUE_REST)
  end

  -- ---- máquina de estados da superfície (precedência _active > _hovered > repouso) ---------
  -- O ACESO troca as TRÊS cousas de uma vez, como a aba eleita: orla glow_ice, enchimento
  -- de horizonte (pelo `bgimage`, que conhece a largura) e tinta escura no nome. Os demais
  -- estados desfazem o `bgimage` (nil), donde o enchimento volta a ser o violeta vertical.
  outer._hovered, outer._active = false, false
  function outer:apply_state()
    if self._active then
      self.bg, inner.bg, inner.bgimage = EDGE_ON, FILL_REST, paint_focus
    elseif self._hovered then
      self.bg, inner.bg, inner.bgimage = EDGE_REST, FILL_HOVER, nil
    else
      self.bg, inner.bg, inner.bgimage = EDGE_REST, FILL_REST, nil
    end
    paint_name()
  end

  -- Methodo `:set_active` — fixa o predicado _active (o segmento do cliente em fóco acende).
  function outer:set_active(on)
    self._active = on and true or false
    self:apply_state()
  end

  -- Methodo `:set_app` — deposita o ícone e o nome de um cliente. O ícone resolve-se pelo
  -- Get_icon (resolvedor canónico do repo: c.class -> SVG do thema); à falta, recahe na
  -- superfície nativa c.icon. O nome colhe-se de c.class (curto/estável), com recúo a c.name.
  function outer:set_app(c)
    if not c then return end
    local img = Get_icon(user_vars.icon_theme, c)
    if not img and c.icon then img = c.icon end
    if img then icon_box:set_image(img) end
    name_text = shorten(c.class or c.name, NAME_MAX)
    paint_name()   -- a tinta sáe do estado vigente, não de uma constante
  end

  -- Methodo `:set_first` — muda a POSIÇÃO na fita sem reconstruir o segmento, para que a
  -- tasklist o reaproveite em qualquer logar. first=true -> vértice convexo (terminus) e
  -- guarnição esquerda maior; demais -> entalhe socket. Reaponta a fórma das duas camadas e
  -- o recúo, e pede novo desenho. Sem isto, uma aba reciclada na posição 1 ostentaria o
  -- entalhe em vez do vértice. Acautelamento de Braga Us.
  function outer:set_first(is_first)
    is_first = is_first and true or false
    local a = is_first and shapes.powerline { flat_left = false }
                        or  shapes.powerline { socket = true }
    inner.shape   = a
    outer.shape   = a
    content.left  = is_first and dpi(mt.seg_pad_l_first) or dpi(mt.seg_pad_l)
    self:emit_signal("widget::redraw_needed")
    self:emit_signal("widget::layout_changed")
  end

  -- ---- toque + hover próprios (atados UMA só vez) --------------
  outer:connect_signal("mouse::enter", function()
    outer._hovered = true; outer:apply_state()
    local wb = mouse.current_wibox; if wb then wb.cursor = "hand1" end
  end)
  outer:connect_signal("mouse::leave", function()
    outer._hovered = false; outer:apply_state()
    local wb = mouse.current_wibox; if wb then wb.cursor = "left_ptr" end
  end)
  if args.on_click then
    outer:buttons(gears.table.join(awful.button({}, 1, function() args.on_click() end)))
  end

  -- Postulado da preservação: possue a sua paleta; dispensa recoloração e invólucro powerline.
  outer._preserve_colors  = true
  outer._preserve_segment = true

  return outer
end

return app_lozenge

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
