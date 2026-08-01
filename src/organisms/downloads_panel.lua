-- ─────────────────────────────────────────────────────────────────────────────────────
-- TRACTADO DO PAINEL "DOWNLOADS" — src/organisms/downloads_panel.lua (SUNCORE HUD)
--
-- Da penna do professor BRAGA US, Geómetra desta Casa. Considere-se a nómina dos
-- TRANSFERIMENTOS EM CURSO: os programmas que, tendo conexão estabelecida á rede,
-- escrevem n'este mesmo instante um ficheiro em directório do utilizador. Cada item
-- responde ás três perguntas do operador:
--   QUEM descarrega (o programma), PARA ONDE (o directório) e DO QUE SE TRACTA
--   (o nome do ficheiro e a sua espécie, deduzida da extensão).
--
-- DO MÉTHODO DA DETECÇÃO (demonstração de Braga Us). Não havendo, sem privilégio de
-- raiz, contadores de rede POR PROCESSO, procede-se por SYLLOGISMO em três premissas:
--   (i)   a premissa da REDE: o pid possue conexão TCP ESTAB (ss -tnpH);
--   (ii)  a premissa da PENNA: o mesmo pid tem descriptor aberto PARA ESCRIPTA sobre
--         ficheiro regular em /home|/mnt|/media|/run/media (a permissão 'w' do
--         symlink de /proc/<pid>/fd é fiel ao modo do descriptor);
--   (iii) a premissa do CRESCIMENTO: o tamanho do ficheiro CRESCEU entre duas
--         amostras (stat), d'onde se deriva a taxa real de gravação.
-- Da conjuncção das três segue-se o download; da taxa, a sua velocidade. Os falsos
-- candidatos (editores que salvam, diários de bases sqlite) expurgam-se por si: ou o
-- descriptor se fecha (some da premissa ii), ou o crescimento cessa (nega-se a iii),
-- ou a extensão é vedada no crivo do awk. Q.E.D.
--
-- Cada linha do viveiro (scroll_list, linhas de 3 andares):
--   PROGRAMMA (bright) ······················· taxa (laranja MOD_ACCENT.net)
--   nome-do-ficheiro (primary, abreviado) ····· tamanho corrente (muted)
--   ~/directório (faint, abreviado) ··········· ESPÉCIE (micro, muted)
-- O clique-sinistro sobre a linha abre o directório no gestor de ficheiros
-- (xdg-open em fórma de TABELLA — sem shell, d'onde nada há que sanear).
--
-- POSTULADO INVIOLÁVEL: amostragem ASSÝNCHRONA por awful.spawn.easy_async_with_shell
-- em gears.timer (2 segundos), adstricta á visibilidade (start/stop_sampling pelo
-- control_center). JÁMAIS io.popen/os.execute — congela o gerenciador (deadlock
-- notório neste domínio). Todo número de stdout passa por tonumber com guarda de nil.
-- ─────────────────────────────────────────────────────────────────────────────────────

local awful = require("awful")
local gears = require("gears")
local wibox = require("wibox")
local dpi   = require("beautiful.xresources").apply_dpi
local p     = require("src.theme.palette")
local mt    = require("src.theme.metrics")
local txt   = require("src.atoms.txt")
local Icon  = require("src.tools.icons")
local scroll_list = require("src.molecules.scroll_list")
local format = require("src.tools.format")

local INTERVAL  = 2            -- segundos entre duas amostras (2 amostras perfazem a taxa)
local MIN_RATE  = 4 * 1024     -- bytes/s: abaixo d'isto não é download, é rumor de fundo
local GRACE_S   = 10           -- segundos que um download estagnado (mas aberto) persiste á vista
local VISIBLE   = 4            -- linhas do viveiro
local ROW_H_DL  = 48           -- altura da linha de 3 andares (3 × cell/micro + folga)
local NAME_MAX  = 30           -- cota do nome do ficheiro (abreviação "middle" preserva a extensão)
local DIR_MAX   = 30           -- cota do directório exhibido
local COMM_MAX  = 18           -- cota do nome do programma

-- ── A SONDA FUNDIDA (Braga Us) ──────────────────────────────────────────────
-- Um só invólucro de shell, seccionado por marcadores @@ (precedente do
-- monitor_bar): a secção SS traz o ss -tnpH cru (o Lua extrahe pid->programma das
-- linhas ESTAB); a secção FILES traz, por pid com conexão ESTAB, os ficheiros
-- abertos PARA ESCRIPTA em directório do utilizador, com o tamanho corrente:
--   F <tab> pid <tab> bytes <tab> caminho
-- O crivo do awk veda os covis de estado (~/.cache, ~/.config, ~/.mozilla,
-- ~/.local/state), os diários de base (sqlite/-wal/-shm/-journal), os registos
-- (.log/.lock/.pid/.sock) e os ficheiros já apagados " (deleted)". A permissão de
-- escripta lê-se do próprio modo do symlink (l.w) — nenhum fork por descriptor.
local PROBE = [[
SS=$(ss -tnpH 2>/dev/null)
echo '@@SS'
printf '%s\n' "$SS"
echo '@@FILES'
TAB="$(printf '\t')"
for pid in $(printf '%s\n' "$SS" | awk '$1=="ESTAB"' | grep -o 'pid=[0-9]*' | cut -d= -f2 | sort -un); do
  ls -l "/proc/$pid/fd" 2>/dev/null | awk -v pid="$pid" '
    /^l.w/ {
      i = index($0, " -> "); if (i == 0) next
      t = substr($0, i + 4)
      if (t !~ /^\/(home|mnt|media|run\/media)\//) next
      if (t ~ /\/\.(cache|config|mozilla|thunderbird|local\/state)\//) next
      if (t ~ /\.(sqlite[0-9]*|log|lock|pid|sock)$/) next
      if (t ~ /(-wal|-shm|-journal)$/) next
      if (t ~ / \(deleted\)$/) next
      printf "%s\t%s\n", pid, t
    }'
done | sort -u | while IFS="$TAB" read -r pid t; do
  sz=$(stat -Lc %s -- "$t" 2>/dev/null) || continue
  printf 'F\t%s\t%s\t%s\n' "$pid" "$sz" "$t"
done
]]

-- ── LEMMA DA ESPÉCIE (de Braga Us): da extensão deduz-se "do que se tracta" ──
-- Os suffixos de obra-em-curso (crdownload do Chrome, part do Firefox, etc.)
-- despem-se ANTES da classificação, para que "relatorio.pdf.crdownload" se
-- reconheça como PDF e não como espécie ignota.
local PARTIAL_EXT = {
  crdownload = true, part = true, partial = true, download = true,
  tmp = true, temp = true, aria2 = true, ["!qb"] = true,
}
local TYPE_BY_EXT = {
  pdf = "PDF", doc = "DOCUMENT", docx = "DOCUMENT", odt = "DOCUMENT", rtf = "DOCUMENT",
  txt = "TEXT", md = "TEXT", epub = "E-BOOK", mobi = "E-BOOK",
  xls = "SPREADSHEET", xlsx = "SPREADSHEET", ods = "SPREADSHEET",
  csv = "DATA", json = "DATA", xml = "DATA", sql = "DATA",
  zip = "ARCHIVE", rar = "ARCHIVE", ["7z"] = "ARCHIVE", tar = "ARCHIVE",
  gz = "ARCHIVE", xz = "ARCHIVE", bz2 = "ARCHIVE", zst = "ARCHIVE",
  iso = "DISC IMAGE", img = "DISC IMAGE",
  mp4 = "VIDEO", mkv = "VIDEO", webm = "VIDEO", avi = "VIDEO", mov = "VIDEO",
  mp3 = "AUDIO", flac = "AUDIO", ogg = "AUDIO", wav = "AUDIO", m4a = "AUDIO", opus = "AUDIO",
  jpg = "IMAGE", jpeg = "IMAGE", png = "IMAGE", gif = "IMAGE", webp = "IMAGE", svg = "IMAGE",
  deb = "PACKAGE", rpm = "PACKAGE", appimage = "PACKAGE", flatpakref = "PACKAGE", apk = "PACKAGE",
  exe = "EXECUTABLE", msi = "EXECUTABLE", jar = "EXECUTABLE", bin = "EXECUTABLE",
  torrent = "TORRENT", ttf = "FONT", otf = "FONT",
}
local function classify(name)
  local n = tostring(name or ""):lower()
  -- despem-se até dois suffixos de obra-em-curso ("filme.mkv.part", "x.pdf.crdownload.tmp")
  for _ = 1, 2 do
    local base, ext = n:match("^(.*)%.([%w!]+)$")
    if base and ext and PARTIAL_EXT[ext] then n = base else break end
  end
  local ext = n:match("%.(%w+)$")
  local kind = ext and TYPE_BY_EXT[ext]
  if not kind then
    kind = (ext and #ext <= 4) and ext:upper() or "FILE"
  end
  return kind
end

-- ── LEMMA fmt_bytes (de Braga Us): octetos em fórma abreviada (612M, 4.7G) ──
local function fmt_bytes(n)
  n = tonumber(n) or 0
  if n >= 1073741824 then return string.format("%.1fG", n / 1073741824) end
  if n >= 1048576 then return string.format("%.0fM", n / 1048576) end
  if n >= 1024 then return string.format("%.0fK", n / 1024) end
  return string.format("%dB", n)
end

-- ── LEMMA pretty_dir (de Braga Us): o lar do utilizador contrahe-se a "~" ──
-- (comparação por prefixo PLANO — jamais gsub com o caminho por padrão Lua).
local HOME = os.getenv("HOME") or ""
local function pretty_dir(d)
  d = tostring(d or "")
  if HOME ~= "" and d:sub(1, #HOME) == HOME then
    return "~" .. d:sub(#HOME + 1)
  end
  return d
end

-- FUNCÇÃO EDIFICADORA DO PAINEL (urdida pelo Doutor Braga Us). Recebe `args`
-- (domínio: largura `w`) e devolve o widget do painel, com a sondagem gated.
return function(args)
  args = args or {}
  local panel = require("src.tools.panel")

  -- LEMMA DA LINHA DE TRÊS ANDARES (de Braga Us): forja uma linha reutilizável do
  -- viveiro — [programma | taxa] / [ficheiro | tamanho] / [directório | espécie].
  -- Referências DIRECTAS ás caixas guardam-se na própria linha (LEMMA R1 — ids
  -- jamais se consultam de volta atravez de containers).
  local function make_row()
    local comm = txt { role = "cell",  text = "", color = p.text_bright }
    local rate = txt { role = "cell",  text = "", color = p.data3, align = "right" }
    local file = txt { role = "cell",  text = "", color = p.text_primary }
    local size = txt { role = "micro", text = "", color = p.text_muted, align = "right" }
    local dir  = txt { role = "micro", text = "", color = p.text_faint }
    local kind = txt { role = "micro", text = "", color = p.text_muted, align = "right" }

    local row = wibox.widget {
      {
        { comm, nil, rate, expand = "inside", layout = wibox.layout.align.horizontal },
        { file, nil, size, expand = "inside", layout = wibox.layout.align.horizontal },
        { dir,  nil, kind, expand = "inside", layout = wibox.layout.align.horizontal },
        layout = wibox.layout.flex.vertical,
      },
      forced_height = dpi(ROW_H_DL),
      bg            = p.transparent,
      widget        = wibox.container.background,
    }
    row._boxes = { comm = comm, rate = rate, file = file, size = size, dir = dir, kind = kind }
    row._dir = nil

    -- clique-sinistro: abre o directório de destino (fórma de tabella — sem shell).
    row:buttons(gears.table.join(
      awful.button({}, 1, function()
        if row._dir and row._dir ~= "" then
          awful.spawn({ "xdg-open", row._dir })
        end
      end)
    ))
    if Hover_signal then Hover_signal(row, p.panel_hi, nil) end

    return row
  end

  -- LEMMA DO PREENCHIMENTO (de Braga Us): povoa (havendo item) ou limpa e occulta
  -- (sendo nil) a linha reutilizável, depondo qualquer bg de hover latente.
  local function set_row(row, item)
    local b = row._boxes
    if item then
      b.comm:set_span(format.shorten(item.comm, COMM_MAX):upper(), p.text_bright)
      b.rate:set_span(item.rate and format.rate(item.rate, "long") or "--", p.data3)
      b.file:set_span(format.shorten(item.file, NAME_MAX, "middle"), p.text_primary)
      b.size:set_span(fmt_bytes(item.size), p.text_muted)
      b.dir:set_span(format.shorten(pretty_dir(item.dir), DIR_MAX, "middle"), p.text_faint)
      b.kind:set_span(item.kind, p.text_muted)
      row._dir = item.dir
      row.visible = true
    else
      for _, box in pairs(b) do box:set_span("") end
      row._dir = nil
      row.bg = p.transparent
      row.visible = false
    end
  end

  local sl = scroll_list {
    visible    = VISIBLE,
    row_height = ROW_H_DL,
    empty_text = "NO ACTIVE DOWNLOADS",
    make_row   = make_row,
    set_row    = set_row,
  }

  -- ── MEMÓRIA DO CRESCIMENTO entre ticks ────────────────────────────────────
  -- hist[caminho] = { size, ts, rate, last_grow }: d'aqui deriva a premissa (iii).
  local hist = {}

  -- THEÓREMA DA ACTUALIZAÇÃO (demonstrado por Braga Us). Colhe a sonda fundida;
  -- da secção SS extrahe pid->programma (só linhas ESTAB — premissa i); da secção
  -- FILES, os ficheiros em escripta (premissa ii) e seus tamanhos; do delta entre
  -- amostras, a taxa (premissa iii). Só ingressam na nómina os itens cuja taxa
  -- excede MIN_RATE, ou que cresceram há menos de GRACE_S (estagnação passageira).
  local function update()
    awful.spawn.easy_async_with_shell(PROBE, function(out)
      out = out or ""
      local ss_sec = out:match("@@SS%s*(.-)@@FILES") or ""
      local f_sec  = out:match("@@FILES%s*(.*)$") or ""

      -- pid -> programma, das linhas ESTAB (o campo users:(("comm",pid=N,fd=M))).
      local comm_by_pid = {}
      for line in ss_sec:gmatch("[^\n]+") do
        if line:match("^%s*(%S+)") == "ESTAB" then
          for comm, pid in line:gmatch('%("([^"]*)",pid=(%d+)') do
            comm_by_pid[pid] = comm_by_pid[pid] or comm
          end
        end
      end

      local now = os.time()
      local items, seen_path = {}, {}
      for pid, sz, path in f_sec:gmatch("F\t(%d+)\t(%d+)\t([^\n]+)") do
        local size = tonumber(sz)
        local comm = comm_by_pid[pid]
        if size and comm and path ~= "" and not seen_path[path] then
          seen_path[path] = true
          local h = hist[path]
          if h then
            local dt = now - h.ts
            if dt <= 0 then dt = INTERVAL end
            local delta = size - h.size
            if delta > 0 then
              h.rate = delta / dt
              h.last_grow = now
            elseif now - (h.last_grow or 0) > GRACE_S then
              h.rate = 0
            end
            h.size, h.ts = size, now
          else
            -- primeira visão: taxa ignota; o item só ingressa provado o crescimento.
            h = { size = size, ts = now, rate = nil, last_grow = 0 }
            hist[path] = h
          end
          local growing = (h.rate or 0) >= MIN_RATE
          local recent  = h.last_grow > 0 and (now - h.last_grow) <= GRACE_S
          if growing or recent then
            local d, f = path:match("^(.*)/([^/]+)$")
            if d and f then
              items[#items + 1] = {
                comm = comm, dir = d, file = f, size = size,
                rate = h.rate, kind = classify(f),
              }
            end
          end
        end
      end

      -- expurgo da memória: caminhos que já não constam da sonda ha mais de 30s.
      for path, h in pairs(hist) do
        if now - h.ts > 30 then hist[path] = nil end
      end

      table.sort(items, function(x, y)
        if (x.rate or 0) ~= (y.rate or 0) then return (x.rate or 0) > (y.rate or 0) end
        return x.file < y.file
      end)
      sl:set_data(items)
    end)
  end

  local sample_timer = gears.timer {
    timeout   = INTERVAL,
    autostart = false,
    call_now  = false,
    callback  = update,
  }

  local outer = panel({
    title  = "DOWNLOADS",
    body   = sl,
    accent = p.data3, -- o laranja do céu — MOD_ACCENT.net, o matiz do módulo NET
    w      = args.w or dpi(mt.panel_w_300),
    right_icon = wibox.widget {
      Icon("net_down", { size = dpi(13), color = p.text_muted }),
      opacity = 0.7,
      widget  = wibox.container.background,
    },
  })

  -- COMPORTAS start/stop_sampling (de Braga Us), consumidas pelo control_center ao
  -- abrir/fechar o dashboard NETWORK. Ao abrir, zera-se a memória (as taxas hão de
  -- provar-se de novo em duas amostras frescas) e amostra-se de prompto; ao fechar,
  -- detém-se o relógio e esvazia-se a nómina (nada de linhas rançosas ao reabrir).
  function outer:start_sampling()
    if self._sampling then return end
    self._sampling = true
    hist = {}
    update()
    sample_timer:start()
  end
  function outer:stop_sampling()
    self._sampling = false
    sample_timer:stop()
    sl:set_data({})
  end

  return outer
end

-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
