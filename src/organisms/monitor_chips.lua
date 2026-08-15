-- ══════════════════════════════════════════════════════════════════════════
--   TRACTADO DOS LOZANGOS DE TELEMETRIA — src/organisms/monitor_chips.lua
--
--   Seja dada a barra superior. Após a concha de governo das abas assenta-se aqui uma
--   fita de SEIS lozangos powerline, que nada exhibem senão o seu RÓTULO:
--
--       ⟨ CPU ⟩⟨ MEM ⟩⟨ SSD ⟩⟨ HD ⟩⟨ GPU ⟩⟨ WWW ⟩
--
--   POSTULADO DA PARCIMÓNIA (decreto do operador). Não há grapho, não há histórico, não
--   há número de percentagem. Cada lozango é um SIGNAL BINÁRIO: em repouso veste o
--   violeta da casa; attingindo o hardware o limiar de alerta (por defeito 80%), veste o
--   MESMO horizonte da aba de trabalho ELEITA (magenta→laranja, tinta escura) — de sorte
--   que o olho, varrendo a barra, reconheça o excesso pela côr que já lhe é familiar.
--
--   DO QUE SE POUPA, em face da MonitorBar que este manuscripto supersede:
--     § quatro line_graph, cada um com quarenta amostras por série e um gradiente
--       recomposto a cada desenho — extinctos;
--     § o relógio de 1s da doca e o pulso de 1,4s do ponto REC — extinctos;
--     § os invólucros de `ping` e de `ss` a cada dois segundos — extinctos;
--     § o popup-doca, a sua reserva de workarea e o seu manejo de geometria — extinctos.
--   Resta UM relógio, de intervallo `chips_interval` (5s por defeito), que lança UM só
--   invólucro de shell por tique; e, d'esse invólucro, as partes CARAS (df e nvidia-smi)
--   só se pedem de `heavy_every` em `heavy_every` tiques.
--
--   PRECEITO INVIOLÁVEL de Braga Us: a sondagem é SEMPRE assíncrona
--   (awful.spawn.easy_async_with_shell). JÁMAIS io.popen/os.execute/sync, que enregelam
--   o gerente de janellas. Todo o desmembramento de stdout passa por tonumber() e por
--   guarda de nil; fonte inexistente (v.g. nvidia-smi ausente) não acende alerta algum.
--
--   Manuscripto da lavra do Doutor Braga Us, Geómetra desta Casa.
-- ══════════════════════════════════════════════════════════════════════════

local awful = require("awful")
local gears = require("gears")
local wibox = require("wibox")
local dpi   = require("beautiful.xresources").apply_dpi
local p     = require("src.theme.palette")
local mt    = require("src.theme.metrics")
local txt   = require("src.atoms.txt")
local chevron_seg = require("src.molecules.chevron_seg")

-- ── DO MANIFESTO DOS LOZANGOS ───────────────────────────────────────────────
-- A ordem é a que o operador dictou: CPU > MEM > SSD > HD > GPU > WWW. O `group` diz
-- qual dashboard o toque abre (o control_center exporta s.dashboard_toggle).
local MANIFEST = {
  { key = "cpu", label = "CPU", group = "system"  },
  { key = "mem", label = "MEM", group = "system"  },
  { key = "ssd", label = "SSD", group = "system"  },
  { key = "hd",  label = "HD",  group = "system"  },
  { key = "gpu", label = "GPU", group = "system"  },
  { key = "www", label = "WWW", group = "network" },
}

-- ── DA LIBRÉ DO ALERTA ──────────────────────────────────────────────────────
-- «Pintando o widget com a mesma côr da área de trabalho selecionada»: a aba eleita
-- (src/molecules/tag_tab.lua, STATES.selected) veste o HORIZONTE data4→data3 com tinta
-- v975 e orla glow_ice. Toma-se-lhe aqui a mesma quaterna.
-- DESVIO documentado: na aba o horizonte corre na HORIZONTAL (dir="h"), porque a aba
-- pinta o seu enchimento por bgimage, que conhece a largura verdadeira. O chevron_seg
-- veste-se por `bg`, cujo descriptor se resolve antes de haver largura — donde aqui o
-- mesmo par de côres corre na VERTICAL. Sobre um lozango de meia dúzia de glyphos a
-- differença de direcção não se distingue; as CÔRES, que é o que o decreto pede, são
-- as mesmas ao dígito. — Braga Us.
local HORIZON    = { stops = { { 0, p.data4 }, { 1, p.data3 } } }  -- o enchimento da aba eleita
local ALERT_FILL = HORIZON
local ALERT_EDGE = p.glow_ice
local ALERT_INK  = p.v975
local REST_INK   = p.glow_ice
-- A ORLA DE REPOUSO fica a do systema (glow_soft, o padrão do chevron_seg): experimentou-se
-- vesti-la do horizonte das abas e o operador preferiu a antiga. Donde o alerta se assignala
-- SÓ pelo enchimento — o horizonte inunda o corpo e a tinta se inverte —, e a orla de
-- repouso é a mesma de toda a fita. (A molécula conserva o punho `edge_off`, caso um dia se
-- queira vestir a orla; aqui não se lhe passa nada.) — Braga Us.

-- ── LEMMA make_chip ─────────────────────────────────────────────────────────
-- Funcção fabril de Braga Us. Domínio: (s) a tela e (cfg) um membro do manifesto.
-- Contra-domínio: taboa { widget, set_alert } — o lozango e o único punho que o governa.
-- INVARIANTE DA PARCIMÓNIA: set_alert(b) é NO-OP quando o estado não muda; donde um
-- hardware quieto não custa repintura alguma, tique após tique.
local function make_chip(s, cfg, first)
  -- ADVERTÊNCIA (Braga Us): NÃO se passa `color` ao átomo txt. Recebendo-a, elle veste-se
  -- por MARKUP (um <span foreground=…>), e o markup vence o `fg` do invólucro — donde a
  -- inversão da tinta ao alerta exigiria recompor a cadeia de markup a cada mudança. Sem
  -- côr, a caixa fica em texto simples e HERDA a tinta do invólucro: virar o alerta custa
  -- uma attribuição de campo, e nenhuma reanálise de Pango.
  local label = txt { role = "fill_tag", text = cfg.label, valign = "center" }
  local ink   = wibox.widget { label, fg = REST_INK, widget = wibox.container.background }

  local seg = chevron_seg {
    content    = ink,
    point_left = false,           -- a fita corre p/ a dextra, como as abas
    flat       = first,           -- o primeiro ABRE a fita (aresta plana); os demais encaixam
    fill_on    = ALERT_FILL,
    edge_on    = ALERT_EDGE,
    -- LEMMA DA COMPENSAÇÃO DO ENCAIXE (Braga Us). O primeiro lozango mete-se chips_tuck px
    -- SOB a concha de governo, donde perde essa medida de largura VISÍVEL: medido ao vivo,
    -- 30px contra os 38px dos irmãos — o lozango do CPU apparecia encolhido. Ora a concha,
    -- que sofre o mesmo encaixe sob a última aba, compensa-o na guarnição
    -- (tagctl_pad_l = tagctl_tuck + 10); segue-se aqui a MESMA lei: á guarnição esquerda
    -- somma-se o encaixe, de sorte que a folga VISÍVEL após a costura iguale a dos demais
    -- e os seis lozangos tenham a mesma medida ao olho. Q.E.D.
    pad_l      = first and (dpi(mt.chips_tuck) + dpi(8)) or nil,
    on_click   = function()
      -- consulta PREGUIÇOSA: o control_center exporta o toggle depois d'esta montagem
      if s.dashboard_toggle then s.dashboard_toggle(cfg.group) end
    end,
  }

  local alert = false
  return {
    widget = seg,
    set_alert = function(on)
      on = on and true or false
      if on == alert then return end   -- nada mudou: nem repintura, nem signal
      alert = on
      seg:set_active(on)
      ink.fg = on and ALERT_INK or REST_INK
    end,
  }
end

-- ══════════════════════════════════════════════════════════════════════════
-- FUNCÇÃO EDIFICADORA. Domínio: (s) a tela. Contra-domínio: o widget da fita.
-- Effeitos: funda UM relógio de sondagem (guardado em s._chips_timer, e o pregresso
-- detido antes, contra o vazamento na recarga) e lê UMA vez a velocidade do enlace.
-- ══════════════════════════════════════════════════════════════════════════
return function(s)
  local UV    = user_vars or {}
  local TEL   = UV.telemetry or {}
  local UMEM  = (UV.performance and UV.performance.memory) or {}
  local IFACE = (UV.network and UV.network.ethernet) or "eno1"

  local ALERT_PCT   = tonumber(TEL.alert_pct) or 80
  local SSD_MOUNT   = TEL.ssd_mount or "/"
  local HD_MOUNT    = TEL.hd_mount                       -- nil = não há disco rotativo
  local INTERVAL    = tonumber(UMEM.chips_interval) or 5
  local HEAVY_EVERY = math.max(1, math.floor(tonumber(TEL.heavy_every) or 6))

  -- ── a fita ────────────────────────────────────────────────────────────────
  local chips = {}
  local row = wibox.layout.fixed.horizontal()
  row.spacing = -dpi(mt.powerline_tip)   -- −T: cada ponta occupa a orla do vizinho
  for i, cfg in ipairs(MANIFEST) do
    -- o lozango do HD só se ergue havendo disco rotativo declarado: hardware que não
    -- existe não se exhibe (preceito do operador).
    if cfg.key ~= "hd" or HD_MOUNT then
      local chip = make_chip(s, cfg, i == 1)
      chips[cfg.key] = chip
      row:add(chip.widget)
    end
  end

  -- INVERSÃO DA ORDEM DE PINTURA — o mesmo lemma da taglist: o `fixed` pinta na ordem de
  -- inserção (direita por cima), donde a aresta plana do vizinho cobriria a ponta do
  -- anterior e ver-se-iam rectângulos costurados. Reverte-se a lista de collocações,
  -- conservando cada (widget, x, y): o mais á ESQUERDA pinta por ÚLTIMO, logo por CIMA.
  do
    local native_layout = row.layout
    function row:layout(ctx, width, height)
      local res = native_layout(self, ctx, width, height)
      for i = 1, math.floor(#res / 2) do
        res[i], res[#res - i + 1] = res[#res - i + 1], res[i]
      end
      return res
    end
  end

  -- ── DA VELOCIDADE DO ENLACE (uma só leitura) ──────────────────────────────
  -- O lozango WWW mede a occupação do enlace: (rx+tx) por segundo sobre a capacidade
  -- negociada. A capacidade lê-se UMA vez de /sys/class/net/<iface>/speed (em Mb/s;
  -- neste écran, 100). Á falta d'ella, adopta-se 1000 — donde o alerta só erra por
  -- prudência (mede menos, não mais).
  local link_bps = (tonumber(TEL.link_mbps) or 1000) * 125000   -- Mb/s -> octetos/s
  awful.spawn.easy_async_with_shell(
    string.format("cat /sys/class/net/%s/speed 2>/dev/null", IFACE:gsub("[^%w_%-%.]", "")),
    function(out)
      local mbps = tonumber((out or ""):match("%d+"))
      if mbps and mbps > 0 then link_bps = mbps * 125000 end
    end
  )

  -- ── ESTADO CONSERVADO entre tiques (os deltas) ────────────────────────────
  local prev_cpu_total, prev_cpu_idle
  local prev_net, prev_net_t
  local tick = 0

  -- Sub-funcção de Braga Us: acende ou apaga um lozango por chave, com guarda de
  -- existência (o HD pode não ter sido erguido) e de valor nulo (fonte ausente ->
  -- deixa-se o estado como está, que ignorância não é alerta).
  local function mark(key, pct)
    local chip = chips[key]
    if not chip or pct == nil then return end
    chip.set_alert(pct >= ALERT_PCT)
  end

  -- ── DA SONDA FUNDIDA (um só invólucro de shell por tique) ─────────────────
  -- Os membros unem-se por nova-linha (equivale a ';', JAMAIS a '&&': um membro falho
  -- não deve engolir os seguintes) e cada secção se demarca por um marcador @@, que
  -- nunca surge na saída de /proc nem do nvidia-smi. As partes LEVES (o /proc e o
  -- /sys, que são leituras de kernel, sem fork) vão em todo tique; as CARAS (df, que
  -- estatiza os systemas de ficheiros, e nvidia-smi, que abre o driver) só de
  -- HEAVY_EVERY em HEAVY_EVERY.
  local LIGHT = table.concat({
    "echo '@@CPU'; head -n1 /proc/stat 2>/dev/null",
    "echo '@@MEM'; head -n3 /proc/meminfo 2>/dev/null",
    string.format("echo '@@NET'; cat /sys/class/net/%s/statistics/rx_bytes /sys/class/net/%s/statistics/tx_bytes 2>/dev/null",
                  IFACE, IFACE),
  }, "\n")
  local HEAVY = table.concat({
    "echo '@@GPU'; nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null",
    string.format("echo '@@DF'; df -P %s %s 2>/dev/null",
                  ("%q"):format(SSD_MOUNT), HD_MOUNT and ("%q"):format(HD_MOUNT) or ""),
  }, "\n")

  -- Funcção de Braga Us que apura o CPU: a percentagem sahe do DELTA entre o tempo
  -- occupado e o ocioso, entre dous tiques (o /proc/stat conta desde o arranque, donde
  -- um valor isolado nada diria). O primeiro tique só semeia o estado.
  local function parse_cpu(sec)
    local nums = {}
    for tok in (sec or ""):gmatch("%d+") do nums[#nums + 1] = tonumber(tok) end
    if #nums < 4 then return nil end
    local idle, total = (nums[4] or 0) + (nums[5] or 0), 0
    for i = 1, #nums do total = total + nums[i] end
    local pct
    if prev_cpu_total and total > prev_cpu_total then
      local dt, di = total - prev_cpu_total, idle - prev_cpu_idle
      pct = (dt - di) / dt * 100
      if pct < 0 then pct = 0 elseif pct > 100 then pct = 100 end
    end
    prev_cpu_total, prev_cpu_idle = total, idle
    return pct
  end

  -- Funcção de Braga Us que afere a memória: usa-se MemTotal − MemAvailable, que é a
  -- pressão VERDADEIRA (o MemFree ignora o cache reclamável e mentiria por excesso).
  local function parse_mem(sec)
    sec = sec or ""
    local total = tonumber(sec:match("MemTotal:%s*(%d+)"))
    local avail = tonumber(sec:match("MemAvailable:%s*(%d+)"))
    if not total or not avail or total <= 0 then return nil end
    local used = total - avail
    if used < 0 then used = 0 end
    return used / total * 100
  end

  -- Funcção de Braga Us que mede a occupação do enlace pelo delta de octetos sobre o
  -- tempo decorrido, em face da capacidade negociada.
  local function parse_net(sec)
    local rx, tx = (sec or ""):match("(%d+)%s+(%d+)")
    rx, tx = tonumber(rx), tonumber(tx)
    if not rx or not tx then return nil end
    local now, sum = os.time(), rx + tx
    local pct
    if prev_net and prev_net_t and now > prev_net_t and sum >= prev_net then
      pct = (sum - prev_net) / (now - prev_net_t) / link_bps * 100
      if pct > 100 then pct = 100 end
    end
    prev_net, prev_net_t = sum, now
    return pct
  end

  -- Funcção de Braga Us que lê a saída do `df -P`: uma linha por ponto de montagem,
  -- a percentagem na quinta columna. Casa-se pelo caminho, não pela ordem — que o df
  -- pode reordenar ou omittir um ponto que não exista.
  local function parse_df(sec)
    local by_mount = {}
    for line in (sec or ""):gmatch("[^\r\n]+") do
      local pct, mount = line:match("(%d+)%%%s+(%S+)%s*$")
      if pct and mount then by_mount[mount] = tonumber(pct) end
    end
    return by_mount[SSD_MOUNT], HD_MOUNT and by_mount[HD_MOUNT] or nil
  end

  local function sample()
    tick = tick + 1
    local heavy = (tick % HEAVY_EVERY == 1)
    awful.spawn.easy_async_with_shell(heavy and (LIGHT .. "\n" .. HEAVY) or LIGHT, function(out)
      out = out or ""
      mark("cpu", parse_cpu(out:match("@@CPU%s*(.-)@@MEM")))
      mark("mem", parse_mem(out:match("@@MEM%s*(.-)@@NET")))
      mark("www", parse_net(out:match("@@NET%s*(.-)@@GPU") or out:match("@@NET%s*(.*)$")))
      if heavy then
        mark("gpu", tonumber((out:match("@@GPU%s*(.-)@@DF") or ""):match("%d+")))
        local ssd, hd = parse_df(out:match("@@DF%s*(.*)$"))
        mark("ssd", ssd)
        mark("hd", hd)
      end
    end)
  end

  -- GUARDA contra o vazamento na recarga: um relógio pregresso seguiria a sondar por
  -- uma fita que ninguém vê. Detem-se ANTES de fundar o novo.
  if s._chips_timer then s._chips_timer:stop() end
  s._chips_timer = gears.timer {
    timeout   = INTERVAL,
    call_now  = true,
    autostart = true,
    callback  = sample,
  }

  return row
end

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
