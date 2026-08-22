-- ══════════════════════════════════════════════════════════════════════════
--   O LIVRO DAS VARIÁVEIS DO UTENTE — src/theme/user_variables.lua
-- ══════════════════════════════════════════════════════════════════════════
-- Seja dado o utente e as suas preferências. Neste livro se depositam todas as
-- variáveis de gosto e de arbítrio (a modkey, o terminal, as fontes, o papel de
-- parede, o autostart, os programmas da doca, et cetera): aqui, e jamais no
-- corpo dos widgets, hão-de residir.
-- POSTULADO do Doutor Braga Us: toda matéria de preferência tem por sede única
-- este ficheiro; emende-se aqui, e em nenhum outro logar. Por conseguinte, quem
-- deseje mudança busque-a só nestas linhas. Q.E.D.
-- Compêndio ordenado com method pelo eminente geómetra BRAGA US.
-- ══════════════════════════════════════════════════════════════════════════
local awful = require("awful")
local dpi = require("beautiful").xresources.apply_dpi
local home = os.getenv("HOME")

-- Desejando-se outros programmas por defeito, outro papel de parede ou outra modkey, emende-se este ficheiro.
user_vars = {

  -- Os leiautes de auto-arranjo (autotiling): a ordem por que se dispõem as janellas.
  layouts = {
    awful.layout.suit.tile,
    awful.layout.suit.tile.left,
    awful.layout.suit.tile.bottom,
    awful.layout.suit.tile.top,
    awful.layout.suit.floating,
    awful.layout.suit.fair,
    awful.layout.suit.fair.horizontal,
    awful.layout.suit.corner.nw,
    awful.layout.suit.corner.ne,
    awful.layout.suit.corner.sw,
    awful.layout.suit.corner.se,
    awful.layout.suit.magnifier,
    awful.layout.suit.max,
    -- (awful.layout.suit.max.fullscreen RETIRADO por decreto do operador. Era o único
    --  leiaute que suprimia as barras — os clientes tomavam o écran inteiro, ignorando os
    --  struts —, donde girar a roda do guia de disposições fazia a barra desapparecer sem
    --  aviso. O suit.max, que fica, dá a janella cheia RESPEITANDO a workarea. Nota: o
    --  glypho "fullscreen.svg" do layout_list fica órphão, e é inócuo.)
    awful.layout.suit.spiral.dwindle,
  },

  -- O thema de ícones, colhido de /usr/share/icons.
  icon_theme = "Papirus-Dark",

  -- Aqui se inscreve o commando de terminal que dá início a qualquer cousa.
  autostart = {
    "sh " .. home .. "/.config/awesome/src/scripts/display_setup.sh",
    "picom --config " .. home .. "/.config/picom.conf"
  },

  -- Digite-se 'ip a' e verifiquem-se os nomes da wlan e da ethernet.
  -- Esta máchina carece de adaptador WiFi: sómente a via cabeada 'eno1'. Wlan vazia = omittem-se as verificações sem fio.
  network = {
    wlan = "",
    ethernet = "eno1"
  },

  -- ─────────────────────────────────────────────────────────────────────────
  -- DOS LOZANGOS DE TELEMETRIA da barra superior (CPU · MEM · SSD · HD · GPU · WWW).
  -- Vide src/organisms/monitor_chips.lua. Aqui se declara SÓ o que é preferência ou
  -- inventário do hardware d'esta machina — nada de côres nem de medidas.
  -- ─────────────────────────────────────────────────────────────────────────
  telemetry = {
    alert_pct = 80,      -- limiar do alerta: d'aqui para cima o lozango acende
    heavy_every = 6,     -- de quantos em quantos tiques se pedem as sondas CARAS (df,
                         -- nvidia-smi). A 5s de intervallo, isto dá meio minuto — folgado
                         -- para a occupação de disco, que não se move, e assaz para a GPU.
    ssd_mount = "/",     -- o NVMe (nvme0n1, LVM sobre dm_crypt): a raiz do systema
    hd_mount = "/opt/project-nomad",  -- o disco ROTATIVO (sda1). Ponha-se nil não havendo
                                      -- disco rotativo: o lozango HD nem se ergue.
    -- link_mbps: nil => lê-se /sys/class/net/<iface>/speed em tempo de execução (aqui a
    -- negociação dá 100 Mb/s, não 1000). Declare-se um número para o fixar á mão.
    link_mbps = nil,
  },

  -- ─────────────────────────────────────────────────────────────────────────
  -- DA GLOBAL AGENDA — a primeira área de trabalho, o écran-agenda gamificado
  -- (vide src/organisms/global_agenda.lua). Aqui só o que é preferência:
  -- ─────────────────────────────────────────────────────────────────────────
  global_agenda = {
    tag = "GLOBAL AGENDA",   -- o nome da tag que ergue o véu (e da tag 1 ao arranque)
    gif_stride = 2,          -- guarda-se 1 quadro em cada N do GIF de fundo (36 quadros
                             -- nativos 1024x576 ≈ 85 MiB residentes; a residência é SÓ da
                             -- estadia na tag — o game_mode evicta os quadros cache_ttl
                             -- segundos após a sahida. Stride 2 = ~42 MiB e metade dos qps.
    gif_interval = 0.06,     -- intervalo por quadro ANTES do stride. MEDIDO por identify:
                             -- delay 6cs por quadro = 16,7 qps nativos (o antigo "10 qps"
                             -- era lenda — o cyclo verdadeiro dura 36 x 0,06 = 2,16 s).
    gif_load_interval = 0.04,-- respiro entre decodificações no laço principal
    alarm_sound  = "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga",
    reward_sound = "/usr/share/sounds/freedesktop/stereo/complete.oga",
  },

  -- ─────────────────────────────────────────────────────────────────────────
  -- DA VIS — a assistente que mora no balcão da GLOBAL AGENDA. Não é figura
  -- pintada por esta Casa: é PROGRAMMA VIVO (o AIRI, bifurcado e rebaptizado,
  -- em ~/Documentos/airi), com cérebro no ollama. Vide src/organisms/vis_window.lua.
  -- ─────────────────────────────────────────────────────────────────────────
  vis = {
    -- WM_CLASS (ou instance) por que o gerenciador a reconhece. O nome vem do
    -- `app.setName('VIS')` do processo principal do Electron, fixado antes do
    -- evento `ready`. Em modo de desenvolvimento o Electron pode annunciar-se
    -- por outro nome; por isso o rol admitte mais de um padrão.
    classes = { "VIS" },
    -- Linha que a ergue. O lançador constrói ante fonte nova e, nas entradas
    -- seguintes, executa directamente o artefacto conservado em disco.
    cmd     = "export PATH=" .. home .. "/.npm-global/bin:$PATH && "
      .. home .. "/.config/awesome/src/scripts/vis_runtime.sh "
      .. home .. "/Documentos/airi",
    -- Padrão do `pgrep -f` que prova se o processo já corre (guarda contra
    -- erguer duas VIS).
    marca   = "stage-tamagotchi",
    arquivo_log = home .. "/.cache/awesome/vis_boot.log",
  },

  -- ─────────────────────────────────────────────────────────────────────────
  -- DO GAME MODE — a GLOBAL AGENDA vestida de systema pleno (vide
  -- src/organisms/game_mode.lua): barra grande ao topo, deck de telemetria
  -- grande ao rodapé, gráficos rolando por fase sub-amostra. Tudo aqui SÓ
  -- vive enquanto a tag da agenda está eleita; fóra d'ella, zero timers.
  -- ─────────────────────────────────────────────────────────────────────────
  game_mode = {
    topbar_h = 48,        -- barra suncore do topo, só na GLOBAL AGENDA
    deck_h = 58,          -- deck de telemetria do rodapé: 53 + 10% (decreto do operador:
                          -- «aumente 10% a altura dos monitores de hardware»), donde fica
                          -- ~20% acima da barra do topo. UMA linha por módulo, gráfico ao
                          -- fundo. Cobre a barra rasa; struts INTACTOS.
    deck_duration = 0.12, -- duração máxima do trajecto entre cartas, em segundos
    deck_fps = 60,        -- cadência máxima do baralho; evita leiaute a 165 Hz
    graph_fps = 30,       -- cadência visual da telemetria; dados chegam a 1 Hz
    quality_window = 30,  -- amostras do percentil que governa a degradação
    quality_high = 1.50,  -- p95 acima d'esta razão desce após duas janelas
    quality_low = 1.15,   -- p95 abaixo d'esta razão sobe após dez janelas
    deck_fps_modes = { 60, 45, 30 },
    graph_fps_modes = { 30, 20, 12 },
    gif_rate_modes = { 1, 1.5, 0 }, -- zero torna o fundo estático
    cache_ttl = 300,      -- segundos após sair da agenda até descartar os quadros do GIF de fundo
    sample_interval = 1,  -- segundos entre amostras das sondas do deck
    heavy_mult = 2,       -- sondas caras (nvidia-smi/hwmon/pactl, ping+ss) a cada N amostras
  },

  -- Estabeleça-se a fonte segundo este formato:
  font = {
    regular = "JetBrainsMono Nerd Font, 14",
    bold = "JetBrainsMono Nerd Font, bold 14",
    extrabold = "JetBrainsMono Nerd Font, ExtraBold 14",
    specify = "JetBrainsMono Nerd Font",
    display = "Xirod" -- fonte de marca e de exhibição (MonitorBar, wordmark) — vide DESIGN_SYSTEM §4
  },

  -- Eis o vosso terminal por defeito.
  terminal = "alacritty",

  -- Eis a modkey: 'mod4' = tecla Super/Windows; 'mod3' = alt; e assim por diante...
  modkey = "Mod4",

  -- Deponha-se o papel de parede neste caminho e com este nome; lícito é também alterar o caminho.
  wallpaper = "/usr/local/share/awesome/themes/default/background.png", -- o clássico papel de parede do systema AwesomeWM

  -- O esquema de nomes do powermenu: userhost = "user@hostname"; fullname = "Nome Sobrenome"; ou qualquer outro...
  namestyle = "userhost",

  -- Enumere-se aqui, separado por vírgulas, cada leiaute de teclado que se use. (rode-se localectl list-keymaps para listar os disponíveis)
  kblayout = { "br", "us" },

  -- O vosso gerenciador de ficheiros, que se abre com super+e.
  file_manager = "nautilus",

  -- O programma de captura de tela, accionado ao premir-se a tecla print.
  screenshot_program = "flameshot gui",

  -- Usando-se o dock, eis como se governa o seu tamanho.
  dock_icon_size = dpi(100),

  -- Ajustes de transparência e de desfoque (blur).
  transparency = {
    panels = {
      enabled = true,
      segment = 0.90,
      segment_edge = 0.96,
      segment_border = 0.96,
      dock = 0.86,
      dock_button = 0.92,
      tab = 0.88,
      overlay = 0.55,
      chart = 0.80,
    },
    clients = {
      enabled = true,
      default_opacity = 1,
      toggle_opacity = 0.86,
      class_defaults = {
        -- Alacritty = 0.90,
      },
    },
    blur = {
      enabled = true,
      strength = 4, -- valor canónico: alinhado ao picom.conf (outrora 7, por deriva). Sua fonte: performance.compositor.blur_strength
    },
  },

  -- ─────────────────────────────────────────────────────────────────────────
  -- DA PERFORMANCE e do temperamento do hardware — fonte única para o
  -- compositor e para o display. Desta sede a Phase 11 tempera o
  -- ~/.config/picom.conf e o display_setup.sh. POSTULADO do Doutor Braga Us,
  -- imposto pela realidade de um só fio (single-thread): saturar a GPU e
  -- conservar o loop de Lua quasi ocioso. Q.E.D.
  -- ─────────────────────────────────────────────────────────────────────────
  performance = {
    refresh_rate = 165,                     -- taxa nativa do DP-0 (confirmada por xrandr) → orçamento de ~6.06ms por frame
    primary_output = "DP-0",
    primary_mode = "3440x1440",
    force_full_composition_pipeline = true, -- vsync no próprio driver NVIDIA (sem rasgo). Sendo false, o vsync do picom HÁ-DE ser true.
    powermizer_max = true,                  -- GPUPowerMizerMode=1: trava os clocks no máximo e mata o tremor da rampa (desktop, sem bateria)
    compositor = {                          -- o picom sobre NVIDIA e glx. Preceitos INVIOLÁVEIS:
      backend = "glx",
      vsync = false,                        -- o FFCP já provê o vsync; vsync em dobro = demora ao mover e redimensionar. Vire-se SÓMENTE junto com o FFCP.
      use_damage = false,                   -- INTERDICTO ABSOLUTO: o valor true faz o picom incorrer em segfault sobre nvidia e glx
      glx_no_stencil = true,                -- ganho de cerca de quinze por cento
      blur_enabled = true,
      blur_strength = 4,                    -- iterações do dual_kawase (valor canónico)
      unredir_if_possible = true,           -- em tela cheia (jogo ou vídeo) contorna-se o compositor → toda a GPU ao serviço
    },
    -- ── DA MEMÓRIA, que nesta casa é de 7,6 GiB e não sobra ────────────────
    -- Botões de troca entre frescura e allocação, antes cravados no corpo dos
    -- organismos. Emende-se AQUI, e em nenhum outro logar (vide o POSTULADO).
    memory = {
      monitor_interval = 1,   -- ÓRPHÃO: a MonitorBar retirou-se ao _attic. Sem consumidor vivo.
      chips_interval = 5,     -- segundos entre amostras dos lozangos de telemetria da barra.
                              -- Cinco, e não um: o lozango é signal BINÁRIO (passou dos 80% ou
                              -- não), e para isso a frescura de um segundo é desperdício de
                              -- fork. Um tique = UM invólucro de shell, e nada mais.
      gif_stride = 1,         -- guarda-se 1 quadro em cada N do GIF do lançador. 150 quadros a
                              -- 110x110 ARGB pesam 7,3 MiB residentes após a primeira abertura
                              -- (o lançador é global — não soffre o TTL da agenda). Stride 2
                              -- corta a metade da fluidez por -3,6 MiB.
      gif_base_interval = 0.05, -- RESERVA por quadro ANTES do stride: só vige quando o
                              -- delays.txt (delays nativos medidos por identify) faltar.
    },
  },

  -- Da inscripção dos programmas da doca — preceito ordenado pelo Doutor Braga Us.
  -- Inscreva-se cada programma exactamente segundo o exemplo que abaixo se contempla.
  -- A PRIMEIRA entrada há-de ser o modo por que se invocaria o programma no
  --   terminal (na dúvida, experimente-se antes de o inscrever).
  -- A SEGUNDA entrada fica ao livre arbítrio do utente (será o nome que se mostra
  --   quando se faz pairar o ponteiro sobre o ícone).
  -- Para os jogos da Steam, guarde-se este mesmo formato (busque-se em
  --   .local/share/applications o ficheiro .desktop, onde reside o número mister):
  --   a fórma { "394360", "Nome", true } — em que o valor verdadeiro (true) adverte
  --   a funcção de que se trata de um jogo da Steam.
  -- Para colher a classe da janella, corra-se  xprop | grep WM_CLASS  e tome-se
  --   a SEGUNDA cadeia de caracteres.
  -- Fórma canónica da entrada: { WM_CLASS, programma, nome, ícone_do_utente, éSteam }
  dock_programs = {
    { "Alacritty", "alacritty", "Alacritty" },
    { "firefox", "firefox", "Firefox" },
    { "discord", "discord", "Discord" },
    { "nautilus", "nautilus", "Nautilus" },
    { "rustdesk", "rustdesk", "RustDesk" } 
  }
}

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
