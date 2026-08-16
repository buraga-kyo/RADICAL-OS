# PRD — SALA DE OPERAÇÕES · a GLOBAL AGENDA como segundo cérebro executável

> Tractado de requisitos lavrado pelo Doutor **BRAGA US**, Professor de Sciências
> Mathemáticas e Geómetra desta Casa, para a reedificação integral da área de
> trabalho GLOBAL AGENDA. Ramo `gamefication/agenda-global`.
> Fontes: varredura do workspace Notion «👽 Eu» (2026-08-15), do organismo
> `src/organisms/global_agenda.lua` e do projecto `~/automacao-notion`.

---

## PROÉMIO

**§1.** Propõe-se converter a GLOBAL AGENDA — hoje um BARALHO de sete cartas que se
percorre com a roda do rato, uma de cada vez — n'uma **SALA DE OPERAÇÕES**: superfície
única, simultânea e activa, que (i) sabe o que o operador fez, (ii) diz o que falta
fazer HOJE, dentro das janellas de tempo que a sua vida real deixa livres, e (iii)
projecta, com arithmetica honesta, PARA ONDE o ritmo corrente o leva em 30, 90 e 365 dias.

**§2.** O escopo abrange: a extincção do baralho como paradigma de navegação; um
armazém local de eventos; sensores passivos; motor de projecção; motor de plano diário;
e a ponte bidireccional com o Notion, que passa a ser **espelho e cofre**, não teclado.

---

## ADVERTÊNCIA PRELIMINAR — O DIAGNÓSTICO, COLHIDO DOS DADOS REAES

**§3.** Não se projecta sobre suposição. Interrogou-se o workspace, e eis o que os
números dizem.

**§3.1 — A Tabela de Hábitos tem batimento cardíaco, e ele parou.**

| Período | Linhas | Treino | Foco | Estudo | Projecto | Dieta | Leitura |
|---|---|---|---|---|---|---|---|
| 2025-04-07 → 2025-05-10 (34 d) | 34 | **24** | 12 | 4 | 5 | 0 | 0 |
| 2026-01-25 → 2026-08-14 | 9 | 0 | 0 | 0 | 0 | 0 | 0 |

Houve um mês de vida real — uma sequência de vinte e quatro treinos em trinta e quatro
dias é disciplina medida, não promessa. Depois, silêncio de quinze meses.

**§3.2 — E, todavia, o systema continua a bater sozinho.** O cron do operador
(`~/automacao-notion`, activo) cria a linha do dia ás 06:30, todo dia. É por isso que
existem linhas em Julho e Agosto de 2026: **os seis quadrados nascem vazios e morrem
vazios**. Segue-se o

> **THEÓREMA DO DEDO AUSENTE.** Não falta base de dados, nem automação, nem desenho:
> falta o DEDO que marca. Toda a energia foi para o lado do armazenamento e nenhuma
> para o lado da captura. O Notion é excellente BIBLIOTHECA e péssima MÃO — exige abrir
> navegador, achar a linha, clicar seis vezes. O operador passa dez horas por dia diante
> d'este WM. **A superfície de captura tem de morar aqui.** Q.E.D.

**§3.3 — Corollário cruel.** As duas colunas JAMAIS marcadas, em toda a história da
base, são **📕 Leitura** e **🍎 Dieta** — precisamente duas das seis frentes que o
operador declara querer (leitor ácido, musculoso). O que não se mede não existe; o que
custa seis cliques não se mede.

**§3.4 — Duas contabilidades divergentes.** `~/automacao-notion/state.json` diz
`nivel 4, xp 300, streaks todas 0`. O `global_agenda_state.lua` diz `xp 80`. Dois livros
de razão para o mesmo homem. **Requisito: fonte única de verdade.**

**§3.5 — As missões do relógio são de outra vida.** O snapshot vigente agenda «Estudar
no BRT» ás 10:00 e 22:30, almoço ás 15:00, academia ás 21:20, leitura á 01:00. O
operador ora trabalha **08:00–18:00 com uma hora de almoço**. O plano precisa nascer da
jornada verdadeira, e não de um horário fóssil.

**§3.6 — O que já existe e não se há-de reconstruir** (achado feliz da varredura):

| Peça | Onde | Serventia nova |
|---|---|---|
| `notion_api.py` | `~/automacao-notion` | cliente official da API (stdlib, v2025-09-03), helpers de propriedade, retries |
| `config.py` | idem | **todos** os IDs: Hábitos, Tarefas, Players, Títulos, Loja, **ShapeFlow (peso/kcal)**, **Treino BD**, **Entradas e Saídas** |
| `.env` (0600) | idem | `NOTION_TOKEN` já emitido e conectado á página «Eu» |
| cron | activo | 06:30 linha do dia · 21:30 watcher de nível/streak · dom 20:00 review |
| `agenda_rules.lua`, `agenda_store.lua`, `agenda_alarm.lua` | `src/tools/` | regras de XP/nível, persistência, alarme — sobrevivem |
| `scale_box`, `line_graph(scroll)`, `mil_panel`, `chevron_seg` | repo | moléculas de desenho — sobrevivem |

---

## POSTULADOS (leis que nenhuma implementação pode violar)

**§4.1 — LEI DOS TRÊS SEGUNDOS.** Registar um facto (treino feito, 12 páginas lidas,
exercício de C resolvido) há-de custar **≤ 3 segundos e ZERO rato**. O que custar mais
não será registado — está provado nos dados (§3.1).

**§4.2 — LEI DA HONESTIDADE.** O systema JÁMAIS inventa progresso. Distingue, em campo
próprio, o **MEDIDO** (sensor) do **DECLARADO** (o operador afirmou). Projecção alguma
apaga esta distincção.

**§4.3 — LEI DO CUSTO ZERO FÓRA DA TAG.** O invariante vigente do modo de jogo
mantém-se: fóra da GLOBAL AGENDA, zero timers de desenho e zero sondagens pesadas.
Exceptua-se UM relógio grosso (≥ 5 min) para nudges e para a ponte Notion.

**§4.4 — LEI DO LIVRO APPENSO.** Todo facto entra n'um **ledger append-only**. Nada se
apaga, nada se reescreve. O estado é DERIVADO do ledger e pode ser reconstruído do zero.

**§4.5 — LEI DA SOBERANIA LOCAL.** A máchina funciona sem rede. O Notion é destino de
cópia e fonte de bibliotheca — nunca dependência de arranque.

**§4.6 — LEI DA JANELLA REAL.** Nenhum plano propõe trabalho em hora occupada. A jornada
(08–18, almoço, faculdade) é dado de primeira classe, não decoração.

---

## AS SEIS FRENTES

**§5.** O operador declara seis vectores. A cada um se prescreve UMA métrica primária
(medível sem mentira), o sensor que a colhe e a projecção que d'ella nasce.

| # | Frente | Métrica primária | Sensor | Projecção 30d |
|---|---|---|---|---|
| 1 | 🧮 **MATEMÁTICA** | minutos deliberados + exercícios resolvidos | marca 1-tecla + timer de sessão | tópicos fechados na trilha |
| 2 | ⚙️ **C/C++ (game dev)** | commits + linhas em `.c/.cpp/.h` + exercícios | `git log` dos repos configurados (passivo) | milestones do projecto de jogo |
| 3 | 💪 **CORPO** | treinos/semana + peso + adesão á dieta | marca 1-tecla; peso do **ShapeFlow** | kg e treinos accumulados |
| 4 | 💰 **CAPITAL** | aporte mensal + saldo | **Entradas e Saídas** (Notion) | patrimônio composto a 12 m |
| 5 | 📕 **LEITURA** | páginas/dia por livro | marca com número (`p` + páginas) | livros terminados no anno |
| 6 | 🎓 **ESTUDO/FACULDADE** | horas por matéria + entregas | matérias do Notion + marca | risco de atraso por matéria |

**§5.1** As seis frentes substituem as seis habilidades cosméticas do Notion
(INTELIGÊNCIA/SHAPE/DISCIPLINA/CONCENTRAÇÃO/CARISMA/CALMA), que são números digitados á
mão e por isso não informam nada. As habilidades passam a ser **derivadas** das frentes.

---

## A JORNADA REAL E AS QUATRO JANELLAS

**§6.** Dado: segunda a sexta, 08:00–18:00, uma hora de almoço.
Da varredura sáe um facto que o operador não mencionou e que **carece de confirmação**:
a base «Matérias GameFlow» declara aulas **19:00–21:50** (Seg/Ter: Modelagem de Software;
Qui/Sex: Programação de Soluções Computacionais; Qua 19:00–20:00: Vida & Carreira).
Se ainda vigora, a noite útil começa ás 22:00 e o plano muda de figura.

**§6.1 — As janellas de captura** (dias úteis, na hypothese SEM faculdade):

| Janella | Hora | Duração | Destinação proposta |
|---|---|---|---|
| **ALVORADA** | 06:40–07:50 | 70 min | matemática (cérebro fresco: o mais caro primeiro) |
| **ALMOÇO** | 12:00–13:00 | 25 min úteis | leitura (livro do dia) |
| **CREPÚSCULO** | 18:20–19:30 | 70 min | C/C++ (projecto de jogo) |
| **NOITE** | 21:00–22:30 | 60 min | revisão espaçada + planeamento do dia seguinte |
| **CORPO** | 3×/semana, 19:30–21:00 | — | treino |

No fim-de-semana, dois blocos longos (03h) para projecto e um para matemática profunda.

---

## ARQUITECTURA EM SEIS CAMADAS

```
  ┌─ 1. SENSORES ────────────────────────────────────────────────┐
  │  git log (C/C++) · foco de janella por classe · teclas/hora  │
  │  marca manual 1-tecla · peso/kcal (Notion ShapeFlow)         │
  └──────────────┬───────────────────────────────────────────────┘
                 v  (evento)
  ┌─ 2. LEDGER append-only ──────────────────────────────────────┐
  │  ~/.local/share/radical/agenda/eventos-YYYY-MM.jsonl         │
  └──────────────┬───────────────────────────────────────────────┘
                 v  (fold)
  ┌─ 3. ESTADO derivado ─────────────────────────────────────────┐
  │  hoje · streaks · XP · moedas · séries diárias por frente    │
  └──────┬─────────────────────────┬─────────────────────────────┘
         v                         v
  ┌─ 4. PROJECÇÃO ──────┐   ┌─ 5. PLANO DO DIA ──────────────────┐
  │ EWMA · bandas ·     │   │ matemática/livro/C do dia, cortados│
  │ atrofia · metas     │   │ á medida das janellas livres       │
  └──────┬──────────────┘   └──────┬─────────────────────────────┘
         v                         v
  ┌─ 6. SALA DE OPERAÇÕES (HUD) ─────────────────────────────────┐
  │  seis zonas fixas, sem scroll, teclado-primeiro              │
  └──────────────────────────────────────────────────────────────┘
                 ^  ponte bidireccional (2h · sahida da tag · 23:50)
  ┌─ PONTE NOTION (reusa ~/automacao-notion/notion_api.py) ──────┐
```

**§7 — O LEDGER.** Uma linha JSON por evento; ficheiro por mez; nunca reescripto.

```json
{"id":"01J...","ts":"2026-08-15T19:42:11-03:00","frente":"c","tipo":"commit",
 "valor":3,"origem":"medido","meta":{"repo":"jogo","linhas":214}}
```

Invariantes: `id` único (ULID) para idempotência na ponte; `origem ∈ {medido, declarado}`
(§4.2); `frente ∈ {mat, c, corpo, capital, leitura, estudo}`. O Lua lê e escreve por
`agenda_store` (linha appensa, sem reler o ficheiro inteiro); a análise pesada corre no
`sqlite3` CLI de fóra do laço principal, por `easy_async`. **Não há binding SQLite em
Lua nesta máchina** — verificado; por isso o ledger é textual e o SQL é auxiliar.

**§8 — SENSORES PASSIVOS** (a peça que quebra o THEÓREMA DO DEDO AUSENTE):

| Sensor | Como | Custo | Regista |
|---|---|---|---|
| **Forja de C** | `git log --since=00:00 --numstat` nos repos de `user_vars.agenda.repos` | 1 spawn/30 min | commits, linhas `.c/.cpp/.h` |
| **Fôco por classe** | signal `client::focus` que já existe no WM + relógio monotónico | ~0 | minutos em alacritty/navegador/estudo |
| **Presença** | `xprintidle` ou fallback por eventos | 1 spawn/5 min | tempo activo real |
| **Corpo** | ShapeFlow do Notion (peso/kcal) na ponte | 1 req/2 h | peso, kcal |
| **Capital** | Entradas e Saídas do Notion | 1 req/dia | aportes, gastos |

O WM é o único programma que vê TUDO o que o operador faz. Usar isso é a diferença entre
um caderno e um instrumento.

**§9 — MOTOR DE PROJECÇÃO.** Seja `x_d` a série diária de uma frente.

- **Ritmo suave**: `r = EWMA(x, meia-vida 7 dias)` — pesa o recente sem esquecer o mês.
- **Duas linhas do futuro**, e é n'este contraste que mora a pergunta do operador:
  - `FUTURO(hoje)  = estado + 30 · x_hoje`  ← «se eu repetir HOJE por um mês»
  - `FUTURO(ritmo) = estado + 30 · r`       ← «se eu mantiver meu ritmo real»
  A distância entre as duas linhas é o **JUÍZO DO DIA**, em unidades da frente
  (páginas, commits, treinos) — não em elogio vago.
- **Atrofia**: sem evento em `n` dias, a frente decae `λ` por dia (`λ` por frente). É a
  modelagem honesta do que os dados de §3.1 mostram: uma frente parada não fica parada,
  regride.
- **Bandas**: cada projecção sáe com `[pessimista, central, optimista]` dos percentis 25/50/75
  dos últimos 30 dias — o operador vê a incerteza, não uma mentira precisa.
- **Custo de opportunidade**: os preços reaes da Loja (149 … 1975 moedas) convertem-se em
  **dias de disciplina ao ritmo corrente**. «NIKE ALPHAFLY 3 = 47 dias no teu ritmo; 19 se
  fechares as seis frentes.»

**§10 — MOTOR DE PLANO.** Todo dia, ás 06:30 (ou ao primeiro despertar da máchina):

1. Lê janellas livres do dia (§6) descontando jornada, aulas e compromissos.
2. Escolhe **uma unidade por frente**, dimensionada á janella:
   - **matemática do dia**: próximo tópico da trilha + 3 exercícios, com **repetição
     espaçada** (1, 3, 7, 21 dias) sobre os tópicos já vistos;
   - **livro do dia**: livro corrente + meta de páginas = `restantes / dias até a meta`;
   - **C do dia**: próximo item do roteiro (do ponteiro ao ECS do jogo), esforço ≤ janella.
3. Emitte o **CONTRATO DO DIA**: três linhas. Aceita-se com UMA tecla. Ás 22:00 o systema
   julga o contracto e escreve o veredicto no ledger e no Notion.

**§11 — A SALA DE OPERAÇÕES.** Morre o baralho vertical; nasce grelha fixa (3440×1440):

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ ESPINHA: BRAGA US · LV 4 · PATENTE · XP ▓▓▓▓░░ · 🪙1.536 · SEXTA 15 AGO      │
│          ESTADO: ⬤ EXPEDIENTE (18:00 em 2h17) · próxima janella: CREPÚSCULO  │
├───────────────┬──────────────────────────────────┬───────────────────────────┤
│ CONTRATO      │   AGORA                          │  SEIS FRENTES             │
│ DO DIA        │   ┌────────────────────────────┐ │  🧮 MAT   ▓▓▓▓▓▓░░ 62%   │
│ ☐ MAT: limites│   │  ⏱  25:00                  │ │     ▁▂▅▇▃▂▁ 7d           │
│ ☐ C: ponteiros│   │  LER · Clean Architecture   │ │  ⚙️ C     ▓▓▓░░░░░ 31%   │
│ ☐ LER: 24 pág │   │  meta 24 pág · 11 lidas     │ │  💪 CORPO ▓▓▓▓▓▓▓░ 84%   │
│ [ENTER] aceita│   │  [SPACE] iniciar sessão     │ │  💰 CAP   ▓▓░░░░░░ 22%   │
├───────────────┤   └────────────────────────────┘ │  📕 LEIT  ▓▓▓▓░░░░ 47%   │
│ ESPELHO 30d   │   HOJE: 3 commits · 42 min mat   │  🎓 EST   ▓▓▓▓▓░░░ 55%   │
│ hoje→ 90 pág  │        0 pág · treino ✓          │                           │
│ ritmo→ 310pág ├──────────────────────────────────┴───────────────────────────┤
│ Δ = −220 pág  │ DIÁRIO DE BORDO — 90 dias                                    │
│ «hoje ficaste │ ▁▁▃▅▇▇▅▃▁▁▂▄▆▇▇▇▅▃▂▁▁▁▃▅▇█▇▅▃▁▁▂▄▆▇ streak 12 · recorde 24  │
│  abaixo de ti»│ [G] palette  [1-6] marcar frente  [P] projecções  [N] Notion │
└───────────────┴──────────────────────────────────────────────────────────────┘
```

Zonas: **ESPINHA** (identidade e estado do relógio) · **CONTRATO DO DIA** · **AGORA**
(uma acção, um cronómetro) · **SEIS FRENTES** (medidores + faísca de 7 d) · **ESPELHO DE
30 DIAS** (§9) · **DIÁRIO DE BORDO** (mapa de calor de 90 dias, streaks) · rodapé de teclas.

**§12 — INTERACÇÃO.** Teclado-primeiro, dentro da tag: `1..6` marca a frente (com
quantidade opcional: `5` `2` `4` = 24 páginas); `SPACE` inicia/pára o cronómetro da
acção corrente; `ENTER` aceita o contracto; `G` abre a paleta de commandos; `P`
alterna projecções (30/90/365); `N` força sincronia. Fóra da tag, os nudges chegam por
notificação — e cada notificação traz acção de UMA tecla.

**§13 — A PONTE NOTION.** Novo script `agenda_bridge.py` **dentro de
`~/automacao-notion`** (reusa `notion_api.py`, `config.py` e o `.env` já existentes):

| Sentido | Quando | O quê |
|---|---|---|
| **SUBIR** | a cada 2 h, ao sahir da tag e ás 23:50 | marca os seis checkboxes do dia na Tabela de Hábitos; cria/actualiza Tarefas GameFlow do contracto; escreve XP/nível no Player; appende o resumo ao Digest Diário |
| **DESCER** | 1×/dia, 06:30 (no cron que já existe) | Matérias, Loja de Recompensas, Áreas, ShapeFlow (peso), Entradas e Saídas → `global_agenda_data.lua` |
| **CONFLICTO** | — | o LOCAL vence para factos do dia corrente; o NOTION vence para bibliotheca (matérias, preços). Nunca se apaga linha do Notion. |
| **IDEMPOTÊNCIA** | — | cursor de ledger (`ultimo_id_enviado`); reenvio de evento já enviado é no-op |

Nenhum token entra no repositório: a ponte lê o `.env` que já mora em
`~/automacao-notion` (0600). O Lua **nunca** fala com a rede — chama o script por
`awful.spawn.easy_async` e lê o JSON de volta.

**§14 — GAMIFICAÇÃO HONESTA.** XP só por evento verificável; **streak com graça** (uma
falha por semana não quebra — punir a vida real produz abandono, e §3.1 é a prova); as
moedas gastam-se contra a Loja verdadeira; os Títulos GameFlow existentes tornam-se
conquistas com critério explícito e visível («LEITOR SÁBIO: 30 dias com ≥ 10 páginas»).

**§15 — INVARIANTES TÉCNICOS HERDADOS** (não negociáveis): véu `type="desktop"` sem
struts; GIF de fundo em cache com `.done`; eviction por TTL; zero CPU fóra da tag; o
`line_graph` em modo scroll com blit em cache; nenhuma IO synchrona no laço principal.

---

## PLANO DE EXECUÇÃO

| Fase | Entrega | Prova de aceitação |
|---|---|---|
| **F0** Sonda | `agenda_bridge.py --dry-run` lê Hábitos e escreve UM checkbox de teste | linha do dia muda no Notion e volta atrás |
| **F1** Ledger | `agenda_store` v2 (append JSONL + fold), migração do estado actual | reconstrução do estado a partir do ledger é idêntica |
| **F2** Sala | grelha das seis zonas, sem scroll, com dados reaes do ledger | Xephyr: HUD completo, 0 CPU fóra da tag |
| **F3** Sensores | git + fôco de janella + presença | um commit em C apparece na frente ⚙️ sem intervenção |
| **F4** Projecção | EWMA, bandas, atrofia, espelho 30/90/365 | números conferem com cálculo á mão em planilha |
| **F5** Plano | contracto do dia, janellas, repetição espaçada | plano de segunda difere do de sábado, e cabe nas janellas |
| **F6** Ponte | subida a cada 2 h + descida diária + cursor | derrubar a rede não perde evento; religar sobe tudo |
| **F7** Polimento | paleta, sons, alarmes, títulos, loja | sessão de uma semana sem tocar no navegador |

Cada fase se decompõe em commits de responsabilidade única (≤ 50 linhas, assunto em
escripta japoneza, corpo em portuguez, conforme a disciplina d'esta Casa).

---

## RISCOS

| Risco | Mitigação |
|---|---|
| Sensor passivo vira vigilância incómoda | tudo desligável em `user_vars.agenda.sensores`; nada sáe da máchina sem ir para o Notion do próprio operador |
| API do Notion muda/limita | ponte isolada n'um script; o WM funciona sem ella |
| Projecção vira profecia auto-realizável de derrota | bandas + linguagem de facto, nunca juízo moral; atrofia visível, mas reversível em um dia de acção |
| Complexidade mata a manutenção | seis frentes fixas, um ledger, um script de ponte. Nenhum framework novo. |
| O operador abandona de novo | a Lei dos Três Segundos é requisito de aceitação, não desejo: qualquer captura que exceda 3 s é DEFEITO |

---

## QUESTÕES AO OPERADOR (respostas mudam o plano)

1. **Faculdade**: as aulas 19:00–21:50 (Seg–Sex) ainda vigoram? Se sim, as janellas de
   §6.1 mudam e o CREPÚSCULO desapparece nos dias de aula.
2. **Treino**: quantos dias por semana e em que horário? (a base «Treino BD» existe)
3. **Livros**: qual o livro corrente e a meta (páginas/dia ou livros/mês)?
4. **C/C++**: qual o projecto de jogo e em que directório? (para o sensor de `git`)
5. **Matemática**: partir de onde — cálculo, álgebra linear, matemática discreta?
6. **Capital**: aporte mensal-alvo e taxa de referência para a projecção composta?
7. **Sensores**: autoriza a contagem de tempo por classe de janella? (fica local)
8. **Peso/dieta**: o ShapeFlow é a fonte, ou prefere marcar no HUD?

---

## MÉTRICAS DE SUCESSO DO PRÓPRIO SYSTEMA

**§16.** O systema será julgado pelos mesmos números que hoje o condenam:

- **≥ 25 dias em 30** com ao menos uma frente marcada (hoje: 0);
- **📕 Leitura e 🍎 Dieta deixam de ser colunas virgens** (hoje: 0 marcas em toda a
  história da base);
- **uma só contabilidade** de XP (hoje: duas, divergentes);
- **≤ 3 s** por captura, medidos em prova;
- **o operador não abre o Notion para registar nada** — só para ler.

---

> ══════════════════════════════════════════════════════════════════════════
> Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
> e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
>                                                          — Braga Us ✒
> ══════════════════════════════════════════════════════════════════════════
