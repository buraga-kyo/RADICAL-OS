/* ══════════════════════════════════════════════════════════════════════
   VALHALLA — comportamento da maquete.
   As constantes de tempo do typewriter são as MESMAS que vão para o Lua:
   BASE = 0.022 s por caractere e a táboa de pausas por pontuação.
   ══════════════════════════════════════════════════════════════════════ */
(() => {
"use strict";

/* ── as sete frentes: código, cor, dose, unidade, valor de hoje, meta ── */
const FRENTES = [
  { f:"mat",     code:"MAT",  cor:"var(--data1)", hoje:42,  meta:60,  un:"min" },
  { f:"c",       code:"ORF",  cor:"var(--data5)", hoje:3,   meta:8,   un:"cmt" },
  { f:"corpo",   code:"COR",  cor:"var(--ok)",    hoje:1,   meta:1,   un:"ses" },
  { f:"dieta",   code:"DIE",  cor:"var(--amber)", hoje:0,   meta:3,   un:"ref" },
  { f:"grana",   code:"R$",   cor:"var(--data2)", hoje:0,   meta:50,  un:"apo" },
  { f:"leitura", code:"LER",  cor:"var(--data3)", hoje:11,  meta:24,  un:"pág" },
  { f:"limpo",   code:"LIM",  cor:"var(--ice)",   hoje:1,   meta:1,   un:"dia" },
];

/* ── falas de exemplo, no registro de barwoman seca ─────────────────── */
const FALAS = [
  "Quarenta e dois minutos de cálculo. Ontem foram noventa. Não vou fingir que não reparei.",
  "Três commits no ORF e nenhuma linha de código no repositório. Um PRD não compila, sabia?",
  "Onze páginas. Faltam treze pro dia empatar com o teu próprio ritmo. Não é comigo que você está competindo.",
  "Trinta e sete dias. Guarda essa sensação — é mais rara do que parece.",
  "A dieta está zerada há nove dias. Eu marco o que acontece, não o que você pretende.",
];

const BASE = 22;                                  /* ms por caractere */
const PAUSA = { ".":240, "!":240, "?":240, "…":300, ",":120, ";":120, ":":120, "—":180 };
const FACES = ["neutra","sorriso","sem_graca","dormindo"];

const $  = s => document.querySelector(s);
const el = (t,c) => { const e=document.createElement(t); if(c) e.className=c; return e; };

/* ── mixer ──────────────────────────────────────────────────────────── */
let sel = 0;
const tubes = $("#tubes");
FRENTES.forEach((fr,i) => {
  const t = el("div","tube"); t.dataset.f = fr.f;
  const pct = Math.min(1, fr.hoje / fr.meta);
  t.innerHTML =
    `<div class="mark">${i===sel?"▼":""}</div>` +
    `<div class="val">${fr.hoje}</div>` +
    `<div class="glass"><i style="height:${(pct*100).toFixed(0)}%;background:${fr.cor}">` +
      `${pct>=1?'<span class="foam"></span>':""}</i></div>` +
    `<div class="step">${i+1}</div>` +
    `<div class="code">${fr.code}</div>`;
  if (i===sel) t.classList.add("sel");
  t.addEventListener("click", () => select(i));
  tubes.appendChild(t);
});
function select(i){
  sel = i;
  [...tubes.children].forEach((t,j) => {
    t.classList.toggle("sel", j===i);
    t.querySelector(".mark").textContent = j===i ? "▼" : "";
  });
}

/* ── mapa de calor: 90 dias, o padrão real (ativo, depois silêncio) ─── */
const heat = $("#heat");
for (let d=0; d<91; d++){
  const c = el("i");
  const v = d < 34 ? 0.30 + 0.70*Math.abs(Math.sin(d*1.7))
          : d < 78 ? 0
          : 0.25*((d-78)/13);
  if (v > 0.03){
    c.style.background = "linear-gradient(180deg,var(--data4),var(--data3))";
    c.style.opacity = (0.28 + 0.72*v).toFixed(2);
  }
  heat.appendChild(c);
}

/* ── typewriter (mesmas constantes do Lua) ──────────────────────────── */
const line = $("#line"), prompt = $("#prompt");
let chain = null, chars = [], shown = 0, falaIx = 0;

function stop(){ if (chain){ clearTimeout(chain); chain = null; } }
function arm(ms){
  if (chain) return;
  chain = setTimeout(() => { chain = null; step(); }, ms);
}
function step(){
  if (shown >= chars.length){ prompt.style.visibility = "visible"; return; }
  shown++;
  line.innerHTML = '<span class="nome">VIS ▸ </span>' + chars.slice(0, shown).join("");
  arm(BASE + (PAUSA[chars[shown-1]] || 0));
}
function diga(txt){
  stop();
  chars = [...txt];                    /* [...] é seguro em UTF-8, como o utf8.offset do Lua */
  shown = 0;
  prompt.style.visibility = "hidden";
  line.innerHTML = '<span class="nome">VIS ▸ </span>';
  arm(140);
}
$("#b-type").addEventListener("click", () => {
  falaIx = (falaIx + 1) % FALAS.length;
  diga(FALAS[falaIx]);
});
document.addEventListener("keydown", e => {
  if (e.key === " " || e.key === "Enter"){ shown = chars.length; step(); }
  const n = parseInt(e.key, 10);
  if (n >= 1 && n <= 7) select(n-1);
});

/* prompt piscando no tique da cena (sem timer próprio no Lua) */
let tick = 0;
setInterval(() => {
  tick++;
  if (prompt.style.visibility !== "hidden") prompt.style.opacity = (tick % 8 < 4) ? "1" : "0.15";
}, 140);

/* ── retrato: expressão + anel de néon que carrega o estado ─────────── */
let faceIx = 0;
$("#b-face").addEventListener("click", () => {
  faceIx = (faceIx + 1) % FACES.length;
  const f = FACES[faceIx];
  $("#vis-face").src = `../../src/assets/vis/${f}.png`;
  $("#z-portrait").dataset.mood = f;
  $("#vis-mood").textContent = f.replace("_"," ").toUpperCase();
});
$("#z-portrait").dataset.mood = "neutra";

/* ── shaker ─────────────────────────────────────────────────────────── */
let resta = 25*60;
setInterval(() => {
  resta = resta > 0 ? resta - 1 : 25*60;
  $("#sh-timer").textContent =
    String(Math.floor(resta/60)).padStart(2,"0") + ":" + String(resta%60).padStart(2,"0");
}, 1000);

/* ── equalizador do jukebox (decorativo, ritmo do tique da cena) ────── */
const eq = $("#eq");
for (let i=0;i<12;i++) eq.appendChild(el("i"));
setInterval(() => {
  [...eq.children].forEach((b,i) => {
    b.style.height = (12 + 76*Math.abs(Math.sin(Date.now()/240 + i*0.7))).toFixed(0) + "%";
  });
}, 120);

/* ── alternadores de dev ────────────────────────────────────────────── */
const body = document.body;
const bind = (id, cls, on) => {
  const cb = $(id);
  const apply = () => body.classList.toggle(cls, cb.checked === on);
  cb.addEventListener("change", apply); apply();
};
bind("#t-grid",  "grid",       true);
bind("#t-zones", "zones",      true);
bind("#t-scan",  "noscan",     false);
bind("#t-limpo", "hide-limpo", true);

function fit(){
  const on = $("#t-fit").checked;
  body.classList.toggle("fit", on);
  const z = on ? Math.min(1, (window.innerWidth - 24) / 3440) : 1;
  document.documentElement.style.setProperty("--zoom", z);
  $("#viewport").style.height = on ? (1440*z + 64) + "px" : "auto";
}
$("#t-fit").addEventListener("change", fit);
window.addEventListener("resize", fit);
fit();

diga(FALAS[0]);
})();
