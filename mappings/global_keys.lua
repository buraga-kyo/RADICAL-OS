-- ═════════════════════════════════════════════════════════════════════════
--   TRACTADO DAS TECLAS GLOBAES do gerenciador de janellas AwesomeWM
-- ═════════════════════════════════════════════════════════════════════════
--
-- Seja dado o systema de atalhos que governa toda a superfície do ecran. Considere-se
-- este manuscripto como a táboa das proposições que ligam cada combinação de teclas
-- (o DOMÍNIO) a uma acção official do gerenciador (o CONTRA-DOMÍNIO). Demonstra-se que
-- a funccão `gears.table.join` reúne tôdas as chaves n'uma só collecção, restituída ao
-- fim por `return`. Abaixo requisitam-se as bibliothecas do systema Awesome.
--
-- POSTULADO: o CÓDIGO aqui é immutável; sómente a glosa muda de voz. Cada proposição
-- foi urdida pelo insigne geómetra Braga Us, para proveito e edificação d'esta Casa.
local gears = require("gears")
local awful = require("awful")
local hotkeys_popup = require("awful.hotkeys_popup")
local ruled = require("ruled")

-- Seja `modkey` a tecla-mestra herdada de user_vars, fundamento de tôda combinação.
local modkey = user_vars.modkey

-- POSTULADO DO BRILHO: outr'ora os globaes BRIGHTNESS_SCRIPT / BACKLIGHT_SEPS eram
-- fixados por src/organisms/brightness_osd.lua. Hoje ambos os consumidores lêem o
-- MESMO fallback defensivo user_vars.brightness (script = o ajudante xrandr; steps =
-- a percentagem cedida a cada pulsação de tecla). Assim o dispôz o Doutor Braga Us.
local brightness = user_vars.brightness or {
  script = awful.util.getdir("config") .. "src/scripts/brightness.sh",
  steps  = 10,
}

-- ── DOS UTENSÍLIOS DA FLUCTUAÇÃO DECLARADA (mod+#22 / mod+Shift+#22) ────────
-- LEMMA DA SANITIZAÇÃO (Braga Us). Do WM_CLASS interrogado só se admitte o
-- alphabeto restricto [%w_.-]. Demonstração: a classe transita d'aqui para uma
-- linha de shell e para o registo rules.txt (tokens delimitados por ';');
-- qualquer glypho estranho ao alphabeto — aspas, cifrões, espaços, o próprio
-- ';' — ou corromperia o registo, ou entregaria ao interpretador uma sentença
-- forjada por janella alheia. O que escapar ao alphabeto rejeita-se in limine,
-- com aviso ao operador, e nada absolutamente se executa. Q.E.D.
local function sane_wm_class(stdout)
  local cls = (stdout or ""):gsub("%s+$", "")
  if cls ~= "" and cls:match("^[%w_%.%-]+$") then return cls end
  require("naughty").notification {
    title   = "rules.txt",
    message = "WM_CLASS recusada pelo alphabeto [%w_.-]: " .. cls:sub(1, 48),
  }
  return nil
end

-- COROLLÁRIO DO REGISTO EXACTO (Braga Us). O rules.txt percorre-se token a
-- token ([^;]+, aparado de brancos) e compara-se por igualdade litteral (==),
-- jamais por padrão — que um fragmento ('browser') não usurpe o inteiro
-- ('qutebrowser'), nem meta-caracteres da classe façam de padrão o que é nome.
local function rules_txt_has(content, cls)
  for token in (content or ""):gmatch("[^;]+") do
    if token:match("^%s*(.-)%s*$") == cls then return true end
  end
  return false
end

-- ── DO TOQUE LIMPO NA TECLA DO WINDOWS (Braga Us) ───────────────────────────
-- PROBLEMA. O operador quer que o lançador de programmas se manifeste SÓMENTE ao
-- premir-se a tecla do Windows. Ora essa tecla É o `modkey`: prendendo-se `Super_L`
-- sem modificador algum, o X entrega-nos a sua pressão E a sua soltura ainda quando
-- ella serve de mero prefixo (v.g. Super+Return). Se se disparasse na PRESSÃO, todo
-- atalho abriria o lançador; se na SOLTURA, sem mais, todo atalho o abriria ao cabo.
-- DEMONSTRAÇÃO DA CURA. Dispara-se na SOLTURA, sob duas guardas conjunctas:
--   (i)  PUREZA — a pressão arma a bandeira `clean`; qualquer OUTRA proposição-tecla
--        deste manuscripto a desarma (o laço de post-processamento, ao fim, ata um
--        ouvinte de "press" a cada tecla que não seja Super). Donde Super+X não
--        deixa o toque limpo.
--   (ii) BREVIDADE — o toque há-de durar no máximo SUPER_TAP_MAX; assim o Super
--        SEGURADO (v.g. arrastar janella com Super+botão, que não é tecla e escapa á
--        guarda (i)) não vale por toque.
-- O tempo mede-se pelo relógio MONOTÓNICO do GLib (µs) — jamais por os.clock(), que
-- conta tempo de CPU, nem por os.time(), de resolução de um segundo. Q.E.D.
local GLib = require("lgi").GLib
local SUPER_TAP_MAX = 0.35            -- segundos: além disto, é tecla SEGURADA, não toque
local super_tap = { clean = false, t0 = 0 }

-- LEMMA MAIOR (Braga Us): `gears.table.join` sôma tôdas as proposições-tecla n'uma
-- única collecção, a qual, após o post-processamento do toque limpo, se restitue.
local keys = gears.table.join(
  -- PROPOSIÇÃO I (Braga Us): modkey+#39 revela a fôlha de auxílio (cheat sheet).
  awful.key(
    { modkey },
    "#39",
    hotkeys_popup.show_help,
    { description = "Cheat sheet", group = "Awesome" }
  ),
  -- NAVEGAÇÃO ENTRE ETIQUETAS — modkey+#113 (Braga Us): recúa à etiqueta anterior.
  awful.key(
    { modkey },
    "#113",
    awful.tag.viewprev,
    { description = "View previous tag", group = "Tag" }
  ),
  -- modkey+#114 (Braga Us): avança à etiqueta seguinte.
  awful.key(
    { modkey },
    "#114",
    awful.tag.viewnext,
    { description = "View next tag", group = "Tag" }
  ),
  -- modkey+#66 (Braga Us): restaura a última etiqueta visitada.
  awful.key(
    { modkey },
    "#66",
    awful.tag.history.restore,
    { description = "Go back to last tag", group = "Tag" }
  ),
  -- modkey+#44 (Braga Us): transfere o fôco ao cliente de índice seguinte.
  awful.key(
    { modkey },
    "#44",
    function()
      awful.client.focus.byidx(1)
    end,
    { description = "Focus next client by index", group = "Client" }
  ),
  -- modkey+#45 (Braga Us): transfere o fôco ao cliente de índice anterior.
  awful.key(
    { modkey },
    "#45",
    function()
      awful.client.focus.byidx(-1)
    end,
    { description = "Focus previous client by index", group = "Client" }
  ),
  -- modkey+Shift+#44 (Braga Us): permuta a posição com o cliente seguinte.
  awful.key(
    { modkey, "Shift" },
    "#44",
    function()
      awful.client.swap.byidx(1)
    end,
    { description = "Swap with next client by index", group = "Client" }
  ),
  -- modkey+Shift+#45 (Braga Us): permuta a posição com o cliente anterior.
  awful.key(
    { modkey, "Shift" },
    "#45",
    function()
      awful.client.swap.byidx(-1)
    end,
    { description = "Swap with previous client by index", group = "Client" }
  ),
  -- modkey+Control+#44 (Braga Us): move o fôco ao ecran seguinte.
  awful.key(
    { modkey, "Control" },
    "#44",
    function()
      awful.screen.focus_relative(1)
    end,
    { description = "Focus the next screen", group = "Screen" }
  ),
  -- modkey+Control+#45 (Braga Us): move o fôco ao ecran anterior.
  awful.key(
    { modkey, "Control" },
    "#45",
    function()
      awful.screen.focus_relative(-1)
    end,
    { description = "Focus the previous screen", group = "Screen" }
  ),
  -- modkey+Shift+#30 (Braga Us): salta prestes ao cliente que reclama urgência.
  -- MUDOU DE CASA. Occupava modkey+#30 (a tecla «u»), que o operador reclamou para
  -- impôr o arranjo americano ao teclado. Duas proposições não podem reger a mesma
  -- combinação — a segunda registada apenas ensombraria a primeira, e o salto ao
  -- cliente urgente morreria em silêncio. Recúa, pois, um degrau, para a mesma
  -- lettra sob «Shift», que jazia livre: a função conserva-se inteira e o seu
  -- endereço permanece mnemónico. — Braga Us.
  awful.key(
    { modkey, "Shift" },
    "#30",
    awful.client.urgent.jumpto,
    { description = "Jump to urgent client", group = "Client" }
  ),
  -- ══ LEMMA DO GRABO ACTIVO, ou POR QUE «Super+q» NÃO OCCIDIA JANELLA ALGUMA ══
  -- O operador pediu que a janella em fóco se fechasse com modkey+«q». A proposição
  -- JÁ EXISTIA — em mappings/client_keys.lua, tecla #24, chamando c:kill() — e todavia
  -- nada sucedia ao premi-la. Eis a demonstração do defeito, colhida em écran nested:
  --
  --   § As teclas de CLIENTE prendem-se (XGrabKey) na janella do cliente; as GLOBAES,
  --     na raiz. Estando um cliente em fóco, a prenda mais funda vence, e o evento
  --     reporta-se na janella d'elle — donde o awesome consulta as teclas do cliente.
  --   § Ora este manuscripto prende TAMBÉM a tecla Super NUA (vide o TOQUE LIMPO,
  --     supra, que abre o lançador orbital). Premido o Super, essa prenda passiva
  --     converte-se em GRABO ACTIVO do teclado, cuja janella é a RAIZ. Emquanto o
  --     Super se conserva premido, TODO evento de tecla se reporta na raiz.
  --   § Segue-se que o «q» seguinte chega ao awesome como se viesse da raiz: consultam-
  --     se as teclas GLOBAES, onde nada havia, e a prenda do cliente jámais se activa.
  --   § Q.E.D. por experiência (Xephyr :5, injecção por XTEST): com a prenda do Super
  --     nu em vigor, Super+q e Super+m (magnificar) nada obram; retirada ella de
  --     root.keys(), ambas obram de pronto. As teclas globaes (v.g. Super+b) sempre
  --     obraram, justamente por serem consultadas na raiz.
  --
  -- CURA: ergue-se aqui a occisão como tecla GLOBAL sobre client.focus. Assim ella é
  -- achada na raiz — que é onde o grabo activo do Super a faz procurar — e continuaria a
  -- valer ainda que o toque limpo do Super se extinguisse um dia (sem prenda no cliente,
  -- a da raiz vence). A guarda de nil é indispensável: sem cliente em fóco (v.g. na
  -- GLOBAL AGENDA, que é claustro sem janellas) a tecla há-de ser inócua, e não erro.
  -- ADVERTÊNCIA ao futuro leitor: pelo mesmo lemma jazem inertes as demais teclas de
  -- client_keys.lua (#41 pleno écran, #42 fluctuar, #58 magnificar, #57 occultar).
  -- Curam-se do mesmo modo; não se tocam aqui por não terem sido pedidas.
  awful.key(
    { modkey },
    "#24",
    function()
      local c = client.focus
      if c then c:kill() end
    end,
    { description = "Close focused client", group = "Client" }
  ),
  -- modkey+#36 (Braga Us): invoca o terminal dictado por user_vars.terminal.
  awful.key(
    { modkey },
    "#36",
    function()
      awful.spawn(user_vars.terminal)
    end,
    { description = "Open terminal", group = "Applications" }
  ),
  -- modkey+Control+#27 (Braga Us): reinicia o próprio gerenciador Awesome.
  awful.key(
    { modkey, "Control" },
    "#27",
    awesome.restart,
    { description = "Reload awesome", group = "Awesome" }
  ),
  -- modkey+#46 (Braga Us): alarga o cliente-mestre em cinco centésimos.
  awful.key(
    { modkey },
    "#46",
    function()
      awful.tag.incmwfact(0.05)
    end,
    { description = "Increase client width", group = "Layout" }
  ),
  -- modkey+#43 (Braga Us): estreita o cliente-mestre em cinco centésimos.
  awful.key(
    { modkey },
    "#43",
    function()
      awful.tag.incmwfact(-0.05)
    end,
    { description = "Decrease client width", group = "Layout" }
  ),
  -- modkey+Control+#43 (Braga Us): acrescenta uma columna à disposição.
  awful.key(
    { modkey, "Control" },
    "#43",
    function()
      awful.tag.incncol(1, nil, true)
    end,
    { description = "Increase the number of columns", group = "Layout" }
  ),
  -- modkey+Control+#46 (Braga Us): subtrahe uma columna à disposição.
  awful.key(
    { modkey, "Control" },
    "#46",
    function()
      awful.tag.incncol(-1, nil, true)
    end,
    { description = "Decrease the number of columns", group = "Layout" }
  ),
  -- modkey+Shift+#65 (Braga Us): elege a disposição (layout) anterior.
  awful.key(
    { modkey, "Shift" },
    "#65",
    function()
      awful.layout.inc(-1)
    end,
    { description = "Select previous layout", group = "Layout" }
  ),
  -- modkey+Shift+#36 (Braga Us): elege a disposição (layout) seguinte.
  awful.key(
    { modkey, "Shift" },
    "#36",
    function()
      awful.layout.inc(1)
    end,
    { description = "Select next layout", group = "Layout" }
  ),
  -- modkey+#40 (Braga Us): abre o lançador de applicações (rofi drun).
  awful.key(
    { modkey },
    "#40",
    function()
      awful.spawn.with_shell(gears.filesystem.get_configuration_dir() .. "src/scripts/app_menu.sh")
    end,
    { descripton = "Application launcher", group = "Application" }
  ),
  -- modkey+#27 (Braga Us): "Leader+r" — abre/fecha o lançador orbital (app_launcher) e a
  -- sua busca. Emitte-se ao ecran primário (única instância). #27 = 'r'; livre sem Control
  -- (modkey+Control+#27 segue reservado ao reinício do Awesome). — Braga Us.
  awful.key(
    { modkey },
    "#27",
    function()
      awesome.emit_signal("app_launcher::toggle", screen.primary)
    end,
    { description = "Toggle app launcher", group = "Applications" }
  ),
  -- A TECLA DO WINDOWS, em toque limpo e breve: abre/fecha o lançador orbital. Vide o
  -- LEMMA DO TOQUE LIMPO, supra, para as duas guardas que a distinguem do prefixo.
  awful.key(
    {},
    "Super_L",
    function()                                       -- pressão: arma o toque
      super_tap.clean = true
      super_tap.t0 = GLib.get_monotonic_time()
    end,
    function()                                       -- soltura: dispara se ainda limpo e breve
      local dt = (GLib.get_monotonic_time() - super_tap.t0) / 1e6
      if super_tap.clean and dt <= SUPER_TAP_MAX then
        awesome.emit_signal("app_launcher::toggle", screen.primary)
      end
      super_tap.clean = false
    end,
    { description = "Toggle app launcher (toque em Super)", group = "Applications" }
  ),
  -- modkey+#23 (Braga Us): abre o permutador de clientes (rofi window).
  awful.key(
    { modkey },
    "#23",
    function()
      awful.spawn("rofi -show window -theme ~/.config/rofi/window.rasi")
    end,
    { descripton = "Client switcher (alt+tab)", group = "Application" }
  ),
  -- Mod1+#23 (Braga Us): idêntico permutador, franqueado pela tecla Alt.
  awful.key(
    { "Mod1" },
    "#23",
    function()
      awful.spawn("rofi -show window -theme ~/.config/rofi/window.rasi")
    end,
    { descripton = "Client switcher (alt+tab)", group = "Application" }
  ),
  -- modkey+#26 (Braga Us): invoca o gerenciador de arquivos.
  awful.key(
    { modkey },
    "#26",
    function()
      awful.spawn(user_vars.file_manager)
    end,
    { descripton = "Open file manager", group = "System" }
  ),
  -- modkey+Shift+#26 (Braga Us): emitte o signal do menu de sesão (powermenu).
  awful.key(
    { modkey, "Shift" },
    "#26",
    function()
      awesome.emit_signal("module::powermenu:show")
    end,
    { descripton = "Session options", group = "System" }
  ),
  -- #107, sem modificador (Braga Us): captura a imagem do ecran (screenshot).
  awful.key(
    {},
    "#107",
    function()
      awful.spawn(user_vars.screenshot_program)
    end,
    { description = "Screenshot", group = "Applications" }
  ),
  -- XF86AudioLowerVolume (Braga Us): abaixa o volume em dous por cento e
  --                annuncia o OSD; effeito assynchrono via easy_async_with_shell.
  awful.key(
    {},
    "XF86AudioLowerVolume",
    function(c)
      awful.spawn.easy_async_with_shell("pactl set-sink-volume @DEFAULT_SINK@ -2%", function()
        awesome.emit_signal("module::volume_osd:show", true)
        awesome.emit_signal("module::slider:update")
        awesome.emit_signal("widget::volume_osd:rerun")
      end)
    end,
    { description = "Lower volume", group = "System" }
  ),
  -- XF86AudioRaiseVolume (Braga Us): eleva o volume em dous por cento e annuncia o OSD.
  awful.key(
    {},
    "XF86AudioRaiseVolume",
    function(c)
      awful.spawn.easy_async_with_shell("pactl set-sink-volume @DEFAULT_SINK@ +2%", function()
        awesome.emit_signal("module::volume_osd:show", true)
        awesome.emit_signal("module::slider:update")
        awesome.emit_signal("widget::volume_osd:rerun")
      end)
    end,
    { description = "Increase volume", group = "System" }
  ),
  -- XF86AudioMute (Braga Us): alterna o silêncio do canal e annuncia o OSD.
  awful.key(
    {},
    "XF86AudioMute",
    function(c)
      awful.spawn("pactl set-sink-mute @DEFAULT_SINK@ toggle")
      awesome.emit_signal("module::volume_osd:show", true)
      awesome.emit_signal("module::slider:update")
      awesome.emit_signal("widget::volume_osd:rerun")
    end,
    { description = "Mute volume", group = "System" }
  ),
  -- XF86MonBrightnessUp (Braga Us): eleva o brilho por software (xrandr) e mostra o OSD.
  awful.key(
    {},
    "XF86MonBrightnessUp",
    function(c)
      -- COROLLÁRIO (Braga Us): não havendo backlight de hardware n'esta máchina,
      -- o brilho é obra do software via xrandr. Veja-se src/scripts/brightness.sh.
      awful.spawn.easy_async_with_shell(
        brightness.script .. " inc " .. tostring(brightness.steps),
        function(stdout)
          awesome.emit_signal("module::brightness_osd:show", true)
          awesome.emit_signal("module::brightness_slider:update")
          awesome.emit_signal("widget::brightness_osd:rerun")
        end
      )
    end,
    { description = "Raise screen brightness", group = "System" }
  ),
  -- XF86MonBrightnessDown (Braga Us): abaixa o brilho por software (xrandr) e mostra o OSD.
  awful.key(
    {},
    "XF86MonBrightnessDown",
    function(c)
      awful.spawn.easy_async_with_shell(
        brightness.script .. " dec " .. tostring(brightness.steps),
        function(stdout)
          awesome.emit_signal("module::brightness_osd:show", true)
          awesome.emit_signal("module::brightness_slider:update")
          awesome.emit_signal("widget::brightness_osd:rerun")
        end
      )
    end,
    { description = "Lower screen brightness", group = "System" }
  ),
  -- XF86AudioPlay (Braga Us): alterna reproducção e pauza via playerctl.
  awful.key(
    {},
    "XF86AudioPlay",
    function(c)
      awful.spawn("playerctl play-pause")
    end,
    { description = "Play / Pause audio", group = "System" }
  ),
  -- XF86AudioNext (Braga Us): avança à faixa sonora seguinte.
  awful.key(
    {},
    "XF86AudioNext",
    function(c)
      awful.spawn("playerctl next")
    end,
    { description = "Play / Pause audio", group = "System" }
  ),
  -- XF86AudioPrev (Braga Us): recúa à faixa sonora anterior.
  awful.key(
    {},
    "XF86AudioPrev",
    function(c)
      awful.spawn("playerctl previous")
    end,
    { description = "Play / Pause audio", group = "System" }
  ),
  -- modkey+#65 (Braga Us): alterna a disposição do teclado (kblayout).
  awful.key(
    { modkey },
    "#65",
    function()
      awesome.emit_signal("kblayout::toggle")
    end,
    { description = "Toggle keyboard layout", group = "System" }
  ),
  -- ── DOS ARRANJOS DIRECTOS (decreto do operador) ──────────────────────────
  -- O giro cyclico (supra) serve enquanto os arranjos são dous; querendo-se um
  -- arranjo CERTO, porém, o cyclo obriga a contar quantas vezes se prema — e a
  -- errar, se o estado corrente não fôr o suposto. Ora se atam as duas lettras
  -- que os nomeiam: «b» de brasileiro, «u» de americano (us). Ambas emittem
  -- "kblayout::set", que o molecular applica por setxkbmap e relê em seguida,
  -- de sorte que premir duas vezes a mesma tecla é idempotente. — Braga Us.
  -- modkey+#56 (a lettra «b»): impõe o arranjo BRASILEIRO.
  awful.key(
    { modkey },
    "#56",
    function()
      awesome.emit_signal("kblayout::set", "br")
    end,
    { description = "Keyboard layout: br", group = "System" }
  ),
  -- modkey+#30 (a lettra «u»): impõe o arranjo AMERICANO.
  awful.key(
    { modkey },
    "#30",
    function()
      awesome.emit_signal("kblayout::set", "us")
    end,
    { description = "Keyboard layout: us", group = "System" }
  ),
  -- modkey+#22 (Braga Us): DECLARA a janella corrente como fluctuante — interroga o
  --                WM_CLASS, ancora a regra e a inscreve em rules.txt se ainda não consta.
  awful.key(
    { modkey },
    "#22",
    function()
      awful.spawn.easy_async_with_shell(
        [[xprop | grep WM_CLASS | awk '{gsub(/"/, "", $4); print $4}']],
        function(stdout)
          -- Sanitiza-se ANTES de tudo: classe fóra do alphabeto nada inscreve.
          local cls = sane_wm_class(stdout)
          if cls then
            -- LEMMA DA CORRESPONDÊNCIA (Braga Us): mesma regra do carregador inicial
            -- (src/core/rules.lua) — âncora exacta, com meta-caracteres escapados.
            local exact = "^" .. cls:gsub("[%-%.%+%[%]%(%)%%%?%*%^%$]", "%%%1") .. "$"
            ruled.client.append_rule {
              rule = { class = exact },
              properties = {
                floating = true
              },
            }
            awful.spawn.easy_async_with_shell(
              "cat ~/.config/awesome/src/assets/rules.txt",
              function(stdout2)
                if rules_txt_has(stdout2, cls) then return end
                -- Pela sanitização supra, `cls` cabe inteiro entre aspas simples;
                -- printf '%s;' furta-se ainda ao echo e aos seus dialectos de '-'.
                awful.spawn.with_shell("printf '%s;' '" .. cls .. "' >> ~/.config/awesome/src/assets/rules.txt")
                local c = mouse.screen.selected_tag:clients()
                for j, client in ipairs(c) do
                  if client.class == cls then
                    client.floating = true
                  end
                end
              end
            )
          end
        end
      )
    end
  ),
  -- modkey+Shift+#22 (Braga Us): REVOGA a fluctuação — remove a classe de rules.txt e
  --                reconduz os clientes visíveis ao regime ladrilhado.
  awful.key(
    { modkey, "Shift" },
    "#22",
    function()
      awful.spawn.easy_async_with_shell(
        [[xprop | grep WM_CLASS | awk '{gsub(/"/, "", $4); print $4}']],
        function(stdout)
          local cls = sane_wm_class(stdout)
          if cls then
            -- LEMMA DA CORRESPONDÊNCIA (Braga Us): mesma regra do carregador inicial
            -- (src/core/rules.lua) — âncora exacta, com meta-caracteres escapados.
            local exact = "^" .. cls:gsub("[%-%.%+%[%]%(%)%%%?%*%^%$]", "%%%1") .. "$"
            ruled.client.append_rule {
              rule = { class = exact },
              properties = {
                floating = false
              },
            }
            -- DEMONSTRAÇÃO DA REMOÇÃO: outr'ora a classe interpolava-se n'um
            -- heredoc de shell (onde $(…) EXECUTA). Ora lê-se o registo, filtra-se
            -- em Lua e reescreve-se SÓ com tokens do alphabeto são — a linha
            -- reescripta é, por construcção, inerte perante o interpretador; de
            -- brinde, tokens espúrios legados saem purgados. Q.E.D.
            awful.spawn.easy_async_with_shell(
              "cat ~/.config/awesome/src/assets/rules.txt",
              function(stdout2)
                local kept = {}
                for token in (stdout2 or ""):gmatch("[^;]+") do
                  local t = token:match("^%s*(.-)%s*$")
                  if t ~= "" and t ~= cls and t:match("^[%w_%.%-]+$") then
                    kept[#kept + 1] = t
                  end
                end
                local line = #kept > 0 and (table.concat(kept, ";") .. ";") or ""
                awful.spawn.with_shell("printf '%s' '" .. line .. "' > ~/.config/awesome/src/assets/rules.txt")
                local c = mouse.screen.selected_tag:clients()
                for j, client in ipairs(c) do
                  if client.class == cls then
                    client.floating = false
                  end
                end
              end
            )
          end
        end
      )
    end
  )
)

-- ── DO POST-PROCESSAMENTO (guarda (i) da PUREZA do toque) ───────────────────
-- Percorre-se a collecção e ata-se, a cada objecto-tecla que NÃO seja o Super, um
-- ouvinte de "press" que desarma a bandeira. Assim, premindo-se Super e depois
-- qualquer atalho deste manuscripto, a soltura do Super já não vale por toque.
for _, k in ipairs(keys) do
  if k.key ~= "Super_L" and k.key ~= "Super_R" then
    k:connect_signal("press", function() super_tap.clean = false end)
  end
end

return keys
-- ════════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ═════════════════════════════════════════════════════════════════════════════
