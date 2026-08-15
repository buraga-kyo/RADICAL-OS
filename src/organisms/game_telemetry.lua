-- ══════════════════════════════════════════════════════════════════════════
--  src/organisms/game_telemetry.lua — O DECK DE TELEMETRIA DO GAME MODE
--  Da penna do professor BRAGA US.
--
--  O deck GRANDE do rodapé da GLOBAL AGENDA: quatro módulos powerline (CPU /
--  MEMORY / GPU / NETWORK) de gráficos ROLANTES — line_graph em modo scroll,
--  fase sub-amostra regida por UM laço de render a game_mode.fps — sobre o
--  espectro do poente (MOD_ACCENT herdado da MonitorBar aposentada).
--
--  POSTULADOS:
--   * SEM STRUTS, JAMAIS: wibox raso (type "menu" — o picom não lhe applica
--     desfoque nem sombra) que COBRE a barra rasa; a agenda é claustro sem
--     janellas, nada ha que reservar.
--   * ZERO CPU FÓRA DA TAG: as sondas e o laço de render só vivem entre
--     api:start() e api:stop() (o game_mode os rege pela tag eleita). O stop
--     DESCARTA os contadores prévios (delta de CPU e de NET) — sem isso a
--     primeira amostra da volta dividiria todo o intervallo occulto e
--     estamparia um pico falso (precedente: system_graph_panel).
--   * As sondas fundidas são CÓPIA da MonitorBar do _attic (nunca require de
--     quarentena): membros por ';'/nova-linha (jamais '&&'), '2>/dev/null'
--     por membro, secções @@ com guarda a nil, ping+ss em fork próprio.
--   * A FASE ancora no POUSO da amostra (relógio monotónico): os quatro
--     gráficos pousam no mesmo callback, donde UMA âncora serve a todos, e o
--     set_phase quádruplo coalesce n'UM repaint (mesmo drawable).
--   * Leituras e células mutam POR AMOSTRA; o laço de render só rege a fase.
-- ══════════════════════════════════════════════════════════════════════════

local awful = require("awful")
local gears = require("gears")
local wibox = require("wibox")
local dpi   = require("beautiful.xresources").apply_dpi
local p     = require("src.theme.palette")
local ft    = require("src.theme.typography")
local mt    = require("src.theme.metrics")
local shapes     = require("src.tools.shapes")
local format     = require("src.tools.format")
local line_graph = require("src.molecules.line_graph")
local Icon  = require("src.tools.icons")
local GLib  = require("lgi").GLib

local GM       = (user_vars and user_vars.game_mode) or {}
-- O graphico só acorda quando pode produzir deslocamento perceptível; a taxa
-- do monitor não governa uma série cujas amostras chegam uma vez por segundo.
local FPS      = math.max(12, tonumber(GM.graph_fps) or 30)
local DECK_H   = tonumber(GM.deck_h) or 53
local INTERVAL = tonumber(GM.sample_interval) or 1
local HEAVY    = math.max(1, math.floor(tonumber(GM.heavy_mult) or 2))
local SAMPLES  = 120 -- pontos visíveis; cada anel semeia SAMPLES+1 (o entrante do scroll)

-- o espectro do poente por módulo (herança da MonitorBar, attic:94-100)
local MOD_ACCENT = {
  gpu    = p.data4,     -- magenta
  cpu    = p.glow_core, -- violeta
  mem    = p.data2,     -- amarelo-sol
  net    = p.data3,     -- laranja (download, frente)
  net_up = p.graph_up,  -- lima-neon (upload, trás)
}

local TIP_LG = dpi(mt.powerline_tip_lg)

local function zeros(n)
  local t = {}
  for i = 1, n do t[i] = 0 end
  return t
end

local function fmt_gib(bytes)
  return string.format("%.1fG", bytes / 1073741824)
end

return function(s, opts)
  opts = opts or {}
  local geo = s.geometry

  -- ── UM MÓDULO DO DECK ─────────────────────────────────────────────────────
  -- Coluna: cabeçalho (íco + marca Xirod + leitura grande) / gráfico rolante /
  -- rodapé de quatro células. Setters no feitio da MonitorBar (set_big,
  -- set_cell, set_cells, push com índice re-invertido: push(1) = série da
  -- frente/accento, como no attic:319).
  local function make_module(cfg)
    local ncolors = #cfg.colors
    local sdefs = {}
    for i = 1, ncolors do
      -- de trás para a frente (a série 1 do line_graph pinta primeiro = fundo)
      sdefs[i] = { color = cfg.colors[ncolors - i + 1], data = zeros(SAMPLES + 1) }
    end
    local graph = line_graph({
      series        = sdefs,
      scroll        = true,
      fill          = true,
      gradient_fill = true,
      fixed100      = cfg.fixed100,
      blend         = cfg.blend,
      grid          = true,
      halo          = true,
      well          = false,
    })

    -- cabeçalho: identidade á esquerda, leitura grande á dextra
    local label_tb = wibox.widget { text = cfg.label, font = ft.game_lbl, valign = "center", widget = wibox.widget.textbox }
    local id_block = wibox.widget {
      { Icon(cfg.icon, { size = dpi(11), color = cfg.colors[1] }), valign = "center", widget = wibox.container.place },
      { label_tb, fg = p.text_bright, widget = wibox.container.background },
      spacing = dpi(6),
      layout  = wibox.layout.fixed.horizontal,
    }
    local bigp = wibox.widget { text = "",   font = ft.game_unit,    valign = "center", widget = wibox.widget.textbox }
    local bigv = wibox.widget { text = "--", font = ft.game_readout, valign = "center", widget = wibox.widget.textbox }
    local bigu = wibox.widget { text = "",   font = ft.game_unit,    valign = "center", widget = wibox.widget.textbox }
    local big  = wibox.widget {
      { bigp, fg = p.text_muted,  widget = wibox.container.background },
      { bigv, fg = p.text_bright, widget = wibox.container.background },
      { bigu, fg = p.text_muted,  widget = wibox.container.background },
      spacing = dpi(3),
      layout  = wibox.layout.fixed.horizontal,
    }
    local header = wibox.widget {
      { id_block, valign = "center", widget = wibox.container.place },
      nil,
      { big, valign = "center", halign = "right", widget = wibox.container.place },
      expand = "inside",
      layout = wibox.layout.align.horizontal,
    }

    -- rodapé: quatro células chave·valor
    local cell_vals, cell_row = {}, { spacing = dpi(12), layout = wibox.layout.fixed.horizontal }
    for i = 1, 4 do
      local ck = wibox.widget { text = cfg.cells[i] or "", font = ft.game_sub, valign = "center", widget = wibox.widget.textbox }
      local cv = wibox.widget { text = "--", font = ft.game_sub, valign = "center", widget = wibox.widget.textbox }
      cell_vals[i] = cv
      cell_row[#cell_row + 1] = wibox.widget {
        { ck, fg = p.text_muted,  widget = wibox.container.background },
        { cv, fg = p.text_bright, widget = wibox.container.background },
        spacing = dpi(5),
        layout  = wibox.layout.fixed.horizontal,
      }
    end

    -- o véu de escurecimento sob o texto (o mesmo temperamento do attic:193-205)
    local darken_memo
    local darken = wibox.widget.base.make_widget()
    function darken:fit(_, w, h) return w, h end
    function darken:draw(_, cr, w, h)
      if not darken_memo then
        darken_memo = gears.color {
          type = "linear", from = { 0, 0 }, to = { 0, h },
          stops = { { 0, p.transparent }, { 0.55, p.a(p.abyss, 0.10) }, { 1, p.a(p.abyss, 0.38) } },
        }
      end
      cr:set_source(darken_memo)
      cr:rectangle(0, 0, w, h); cr:fill()
    end

    -- DECK DE UMA LINHA (53px por decreto: ~10% sobre a barra do topo — o
    -- desenho da doca rasa do attic, em corpo maior): o gráfico rolante é o
    -- FUNDO de altura plena; por cima, uma só linha [íco+marca | leitura].
    -- As quatro células NÃO se assentam na árvore — os textboxes seguem
    -- instanciados, de sorte que set_cell/set_cells continuem válidos e os
    -- parsers não careçam de emenda (o contracto do attic). — Braga Us.
    local _ = cell_row -- (fóra da árvore; vide o escólio supra)
    local line = wibox.widget {
      header,
      left  = cfg.first and dpi(mt.mon_mod_pad_first or 26) or dpi(mt.mon_mod_pad or 18) + TIP_LG,
      right = dpi(mt.mon_mod_pad or 18) + TIP_LG,
      widget = wibox.container.margin,
    }
    -- o stack estica a linha á altura plena do módulo; os textboxes (todos
    -- valign="center") centram o texto por si — centrador algum é necessário.
    local body = wibox.widget {
      graph,
      darken,
      line,
      layout = wibox.layout.stack,
    }

    -- a fórma do chevron: o 1º módulo abre convexo; os demais recebem a concha
    local shape_fn = cfg.first
      and shapes.powerline({ tip = TIP_LG, flat_left = false })
      or  shapes.powerline({ tip = TIP_LG, socket = true })

    -- miolo v950->abyss e aresta glow_soft->v700 (a "seta" do kit, attic:272-306).
    -- LEMMA DA TELA GRAVADA nas MOLDURAS: o set_phase dos gráficos suja a sua
    -- região 60x/s, e os bgimage POR TRÁS d'ella (gradiente + scanlines do
    -- módulo inteiro) interceptam a região — sem memo, re-riscavam-se a cada
    -- quadro (medido: ~75% de um core no deck). Grava-se UMA vez por medida
    -- e blita-se, como na decoração do mil_panel. — Braga Us.
    local CAIRO = require("lgi").cairo
    local function memo_bgimage(render)
      local surf, mw, mh
      return function(_, cr, w, h)
        if not surf or mw ~= w or mh ~= h then
          surf = CAIRO.ImageSurface(CAIRO.Format.ARGB32, math.ceil(w), math.ceil(h))
          render(CAIRO.Context(surf), w, h)
          mw, mh = w, h
        end
        cr:set_source_surface(surf, 0, 0)
        cr:paint()
      end
    end
    local inner_grad = gears.color {
      type = "linear", from = { 0, 0 }, to = { 0, dpi(DECK_H) },
      stops = { { 0, p.a(p.v950, 0.94) }, { 1, p.a(p.abyss, 0.97) } },
    }
    local frame_grad = gears.color {
      type = "linear", from = { 0, 0 }, to = { 0, dpi(DECK_H) },
      stops = { { 0, p.a(p.glow_soft, 0.8) }, { 1, p.a(p.v700, 0.8) } },
    }
    local inner = wibox.widget {
      body,
      bg      = p.transparent,
      shape   = shape_fn,
      bgimage = memo_bgimage(function(cr, w, h)
        cr:set_source(inner_grad)
        cr:rectangle(0, 0, w, h); cr:fill()
        shapes.scanlines(cr, w, h, { color = cfg.colors[1], alpha = 0.03, spacing = dpi(3) })
      end),
      widget = wibox.container.background,
    }
    local frame = wibox.widget {
      { inner, margins = dpi(mt.mon_edge or 2), widget = wibox.container.margin },
      bg      = p.transparent,
      shape   = shape_fn,
      bgimage = memo_bgimage(function(cr, w, h)
        cr:set_source(frame_grad)
        cr:rectangle(0, 0, w, h); cr:fill()
      end),
      widget = wibox.container.background,
    }

    return {
      widget = frame,
      graph  = graph,
      push   = function(i, v) graph:push(ncolors - i + 1, v) end,
      set_big = function(prefix, value, unit)
        if prefix ~= nil then bigp.text = prefix end
        if value  ~= nil then bigv.text = value end
        if unit   ~= nil then bigu.text = unit end
      end,
      set_cell = function(i, v)
        if cell_vals[i] and v ~= nil then cell_vals[i].text = v end
      end,
      set_cells = function(vals)
        for i = 1, 4 do
          if vals[i] ~= nil and cell_vals[i] then cell_vals[i].text = vals[i] end
        end
      end,
    }
  end

  local mod_cpu = make_module {
    key = "cpu", label = "CPU", icon = "cpu", first = true,
    colors = { MOD_ACCENT.cpu }, fixed100 = true,
    cells = { "LOAD", "TEMP", "CLK", "CORES" },
  }
  local mod_mem = make_module {
    key = "mem", label = "MEMORY", icon = "mem",
    colors = { MOD_ACCENT.mem }, fixed100 = true,
    cells = { "USED", "CACHE", "SWAP", "BUFF" },
  }
  local mod_gpu = make_module {
    key = "gpu", label = "GPU", icon = "gpu",
    colors = { MOD_ACCENT.gpu }, fixed100 = true,
    cells = { "USE", "TEMP", "CLK", "VRAM" },
  }
  local mod_net = make_module {
    key = "net", label = "NETWORK", icon = "net",
    colors = { MOD_ACCENT.net, MOD_ACCENT.net_up }, -- frente=down, trás=up
    fixed100 = false, blend = "screen",
    cells = { "DOWN", "UP", "PING", "CONN" },
  }
  local MODULES = { mod_cpu, mod_mem, mod_gpu, mod_net }

  -- ── ESTADO ENTRE TICKS + PARSERS (cópia fiel do attic:664-816) ────────────
  local prev_cpu_total, prev_cpu_idle = nil, nil
  local prev_rx, prev_tx, prev_net_time = nil, nil, nil
  local last_gpu = 0
  local tick, active, geracao = 0, false, 0
  local last_sample_us = nil
  local sonda_simples_em_voo, sonda_pesada_em_voo, sonda_rede_em_voo

  local function parse_cpu(out)
    out = out or ""
    local nums = {}
    for tok in out:gmatch("%d+") do nums[#nums + 1] = tonumber(tok) end
    if #nums < 4 then return end
    local idle = (nums[4] or 0) + (nums[5] or 0)
    local total = 0
    for i = 1, #nums do total = total + (nums[i] or 0) end
    local pct = 0
    if prev_cpu_total and prev_cpu_idle then
      local dt, di = total - prev_cpu_total, idle - prev_cpu_idle
      if dt > 0 then pct = (dt - di) / dt * 100 end
    end
    prev_cpu_total, prev_cpu_idle = total, idle
    if pct < 0 then pct = 0 elseif pct > 100 then pct = 100 end
    local r = math.floor(pct + 0.5)
    mod_cpu.set_big("", tostring(r), "%")
    mod_cpu.push(1, r)
    mod_cpu.set_cell(1, r .. "%")
  end

  local function parse_cpu_extra(out)
    out = out or ""
    local temp_m = tonumber(out:match("TEMP:(%d+)"))
    local mhz    = tonumber(out:match("MHZ:(%d+)"))
    local cores  = tonumber(out:match("CORES:(%d+)"))
    mod_cpu.set_cell(2, temp_m and string.format("%d°", math.floor(temp_m / 1000 + 0.5)) or "--")
    mod_cpu.set_cell(3, mhz and string.format("%.1fG", mhz / 1000) or "--")
    mod_cpu.set_cell(4, cores and tostring(cores) or "--")
  end

  local function parse_mem(out)
    out = out or ""
    local total   = tonumber(out:match("MemTotal:%s*(%d+)")) -- kibibytes
    local avail   = tonumber(out:match("MemAvailable:%s*(%d+)"))
    local cached  = tonumber(out:match("\nCached:%s*(%d+)")) or tonumber(out:match("^Cached:%s*(%d+)"))
    local buffers = tonumber(out:match("Buffers:%s*(%d+)"))
    local sw_t = tonumber(out:match("SwapTotal:%s*(%d+)"))
    local sw_f = tonumber(out:match("SwapFree:%s*(%d+)"))
    if not total or not avail or total <= 0 then return end
    local used = total - avail
    if used < 0 then used = 0 end
    local pct = math.floor(used / total * 100 + 0.5)
    local swap_pct = 0
    if sw_t and sw_f and sw_t > 0 then swap_pct = math.floor((sw_t - sw_f) / sw_t * 100 + 0.5) end
    mod_mem.set_big("", tostring(pct), "%")
    mod_mem.set_cells {
      fmt_gib(used * 1024),
      cached and fmt_gib(cached * 1024) or "--",
      string.format("%d%%", swap_pct),
      buffers and fmt_gib(buffers * 1024) or "--",
    }
    mod_mem.push(1, pct)
  end

  local function parse_gpu(out)
    out = out or ""
    -- partição por vírgula (o campo "[N/A]" torna-se nil SEM deslocar os índices)
    local f, i = {}, 0
    for tok in out:gmatch("[^,]+") do
      i = i + 1
      f[i] = tonumber(tok:match("[%d%.]+"))
    end
    if not f[1] then
      mod_gpu.set_big("", "--", "%")
      mod_gpu.set_cells { "--", "--", "--", "--" }
      return
    end
    local util = f[1] or 0
    if util < 0 then util = 0 elseif util > 100 then util = 100 end
    local r = math.floor(util + 0.5)
    last_gpu = r
    mod_gpu.set_big("", tostring(r), "%")
    mod_gpu.set_cells {
      string.format("%d%%", r),
      f[2] and string.format("%d°", math.floor(f[2] + 0.5)) or "--",
      f[3] and string.format("%d", math.floor(f[3] + 0.5)) or "--",
      (f[4] and f[5] and f[5] > 0) and string.format("%.1fG", f[4] / 1024) or "--",
    }
  end

  local function parse_net(out)
    out = out or ""
    local rx_sum, tx_sum = 0, 0
    for line in out:gmatch("[^\r\n]+") do
      local ifn, rest = line:match("^%s*([%w%-%._]+):%s*(.+)$")
      if ifn and ifn ~= "lo" and rest then
        local fields = {}
        for tok in rest:gmatch("%S+") do fields[#fields + 1] = tonumber(tok) end
        if fields[1] then rx_sum = rx_sum + fields[1] end
        if fields[9] then tx_sum = tx_sum + fields[9] end
      end
    end
    -- O relógio monotónico mede o intervallo real da sonda, sem degraus de um
    -- segundo nem saltos quando o relógio civil é corrigido.
    local instante = GLib.get_monotonic_time() / 1e6
    local up_rate, down_rate = 0, 0
    if prev_rx and prev_tx and prev_net_time then
      local dt = instante - prev_net_time
      if dt <= 0 then dt = INTERVAL end
      local d_rx, d_tx = rx_sum - prev_rx, tx_sum - prev_tx
      if d_rx < 0 then d_rx = 0 end
      if d_tx < 0 then d_tx = 0 end
      down_rate = d_rx / dt
      up_rate   = d_tx / dt
    end
    prev_rx, prev_tx, prev_net_time = rx_sum, tx_sum, instante
    mod_net.set_big("↓", format.rate(down_rate, "compact"), "/s")
    mod_net.set_cell(1, format.rate(down_rate, "compact"))
    mod_net.set_cell(2, format.rate(up_rate, "compact"))
    mod_net.push(1, down_rate / 1024) -- frente (laranja): download em KiB/s
    mod_net.push(2, up_rate   / 1024) -- trás (lima): upload, escala partilhada
  end

  local function update_net_extra(geracao_da_sonda)
    if sonda_rede_em_voo then return end
    sonda_rede_em_voo = geracao_da_sonda
    local script = [[
      GW=$(ip route 2>/dev/null | awk '/^default/{print $3; exit}')
      P=
      if [ -n "$GW" ]; then
        P=$(ping -c1 -W1 "$GW" 2>/dev/null | awk -F'time=' '/time=/{split($2,a," ");print a[1];exit}')
      fi
      echo "PING:${P:-}"
      echo "CONN:$(ss -tn 2>/dev/null | grep -c ESTAB)"
    ]]
    awful.spawn.easy_async_with_shell(script, function(out)
      if sonda_rede_em_voo == geracao_da_sonda then sonda_rede_em_voo = nil end
      if not active or geracao_da_sonda ~= geracao then return end
      out = out or ""
      local ping = tonumber(out:match("PING:([%d%.]+)"))
      local conn = tonumber(out:match("CONN:(%d+)"))
      mod_net.set_cell(3, ping and string.format("%dms", math.floor(ping + 0.5)) or "--")
      mod_net.set_cell(4, conn and tostring(conn) or "--")
    end)
  end

  -- ── AS SONDAS FUNDIDAS (cópia do attic:857-901; regras no cabeçalho) ──────
  local SAMPLE_1S = "echo '@@CPU'; cat /proc/stat 2>/dev/null | head -n 1; "
                 .. "echo '@@MEM'; cat /proc/meminfo 2>/dev/null; "
                 .. "echo '@@NET'; cat /proc/net/dev 2>/dev/null"
  local SAMPLE_HEAVY = [[
echo '@@GPU'; nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,clocks.current.graphics,memory.used,memory.total,fan.speed --format=csv,noheader,nounits 2>/dev/null
echo '@@CPUX'
T=--; for h in /sys/class/hwmon/hwmon*; do n=$(cat "$h/name" 2>/dev/null); case "$n" in
  k10temp|zenpower|coretemp) T=$(cat "$h/temp1_input" 2>/dev/null); break;; esac; done
echo "TEMP:$T"
echo "MHZ:$(awk '/cpu MHz/{s+=$4;n++} END{if(n>0)printf "%.0f", s/n}' /proc/cpuinfo 2>/dev/null)"
echo "CORES:$(nproc 2>/dev/null)"
]]

  local function sample_tick()
    tick = tick + 1
    -- Cada leva recebe o sello da entrada corrente; respostas d'uma estadia
    -- anterior morrem ainda que cheguem depois da reentrada na tag.
    local geracao_da_sonda = geracao
    if not sonda_simples_em_voo then
      sonda_simples_em_voo = geracao_da_sonda
      awful.spawn.easy_async_with_shell(SAMPLE_1S, function(out)
        if sonda_simples_em_voo == geracao_da_sonda then sonda_simples_em_voo = nil end
        if not active or geracao_da_sonda ~= geracao then return end
        last_sample_us = GLib.get_monotonic_time()
        out = out or ""
        parse_cpu(out:match("@@CPU%s*(.-)@@MEM") or "")
        parse_mem(out:match("@@MEM%s*(.-)@@NET") or "")
        parse_net(out:match("@@NET%s*(.*)$") or "")
        mod_gpu.push(1, last_gpu)
      end)
    end
    if tick % HEAVY == 1 and not sonda_pesada_em_voo then
      sonda_pesada_em_voo = geracao_da_sonda
      awful.spawn.easy_async_with_shell(SAMPLE_HEAVY, function(out)
        if sonda_pesada_em_voo == geracao_da_sonda then sonda_pesada_em_voo = nil end
        if not active or geracao_da_sonda ~= geracao then return end
        out = out or ""
        parse_gpu(out:match("@@GPU%s*(.-)@@CPUX") or "")
        parse_cpu_extra(out:match("@@CPUX%s*(.*)$") or "")
      end)
      update_net_extra(geracao_da_sonda)
    end
  end

  local sample_timer = gears.timer { timeout = INTERVAL, autostart = false, callback = sample_tick }

  -- ── O LAÇO DE RENDER (um só para os quatro gráficos) ──────────────────────
  local render_timer = gears.timer {
    timeout   = 1 / FPS,
    autostart = false,
    callback  = function()
      if opts.deck_is_animating and opts.deck_is_animating() then return end
      if not last_sample_us then return end
      local f = (GLib.get_monotonic_time() - last_sample_us) / (INTERVAL * 1e6)
      for i = 1, #MODULES do MODULES[i].graph:set_phase(f) end
    end,
  }

  -- ── O DECK ────────────────────────────────────────────────────────────────
  local row = { spacing = -TIP_LG, layout = wibox.layout.flex.horizontal }
  for i = 1, #MODULES do row[#row + 1] = MODULES[i].widget end

  local deck = wibox {
    screen  = s,
    type    = "menu",
    visible = false,
    ontop   = false,
    x       = geo.x,
    y       = geo.y + geo.height - dpi(DECK_H),
    width   = geo.width,
    height  = dpi(DECK_H),
    bg      = p.base,
  }
  -- NADA de stack aqui: o stack ESTICA todo filho á geometria plena (um
  -- background nu de forced_height=2 vira lençol de horizonte sobre o deck
  -- inteiro — visto no Xephyr). align.vertical: régua de 2px fixa no TOPO,
  -- fileira de módulos esticada ao resto (expand="inside"). — Braga Us.
  deck:setup {
    {
      -- a régua do HORIZONTE no topo do deck (a orla que encara o baralho)
      forced_height = dpi(2),
      bg = gears.color {
        type = "linear", from = { 0, 0 }, to = { geo.width, 0 },
        stops = { { 0, p.data4 }, { 1, p.data3 } },
      },
      widget = wibox.container.background,
    },
    wibox.widget(row),
    nil,
    expand = "inside",
    layout = wibox.layout.align.vertical,
  }

  -- a roda sobre o deck também navega o baralho da agenda
  if opts.deck_step then
    deck:buttons(gears.table.join(
      awful.button({}, 4, function() opts.deck_step(-1) end),
      awful.button({}, 5, function() opts.deck_step(1) end),
      awful.button({}, 2, function() if opts.deck_home then opts.deck_home() end end)
    ))
  end

  local function on_geometry()
    geo = s.geometry
    deck.x, deck.y = geo.x, geo.y + geo.height - dpi(DECK_H)
    deck.width = geo.width
  end
  s:connect_signal("property::geometry", on_geometry)

  -- ── A API DO GAME_MODE ────────────────────────────────────────────────────
  local api = { deck = deck, _mods = MODULES }

  function api:start()
    if active then return end
    active, tick, geracao = true, 0, geracao + 1
    sample_tick() -- amostra imediata (semeia contadores; a 2ª já produz deltas)
    sample_timer:start()
    render_timer:start()
    deck.visible = true -- re-mapeia ACIMA da wibar sempre-mapeada, a cada entrada
  end

  function api:stop()
    if not active then return end
    active = false
    sample_timer:stop()
    render_timer:stop()
    -- descarta os contadores: a primeira amostra da volta re-semeia em vez de
    -- dividir todo o intervallo occulto (pico falso — vide o cabeçalho)
    prev_cpu_total, prev_cpu_idle = nil, nil
    prev_rx, prev_tx, prev_net_time = nil, nil, nil
    last_sample_us = nil
    deck.visible = false
  end

  return api
end
-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
