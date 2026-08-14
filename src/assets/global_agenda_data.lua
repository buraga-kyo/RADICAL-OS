-- ══════════════════════════════════════════════════════════════════════════
--   O LIVRO DO SEGUNDO CÉREBRO — src/assets/global_agenda_data.lua
-- ══════════════════════════════════════════════════════════════════════════
-- Instantâneo (snapshot) do Notion do operador — a página «👽 Eu» e as suas
-- bases (Players GameFlow, ✅ Tarefas, Hábitos, Central de Controle, Loja de
-- Recompensas) — transcripto a Lua puro em 2026-08-14, para que a área de
-- trabalho GLOBAL AGENDA o consuma sem rede, sem token e sem demora.
-- POSTULADO: este ficheiro é DADO, não código: nenhuma funcção, nenhum efeito.
-- Para o refrescar, sincronize-se com o Notion ou emende-se à mão. O estado
-- MUTÁVEL (quests feitas, XP,
-- moedas, alarmes) NÃO mora aqui — vive em global_agenda_state.lua, que o
-- organismo escreve por si. — Braga Us.
-- ══════════════════════════════════════════════════════════════════════════
return {
  synced_at   = "2026-08-14",
  notion_page = "https://app.notion.com/p/pesquisas/Eu-1121bfcd0cb48007b3cdfff390030eca",

  -- ── O JOGADOR (base Players GameFlow) ─────────────────────────────────────
  player = {
    name   = "BRAGA US",
    class  = "EXECUTOR PRODUTIVO", -- o título vigente
    wallet = "🪙 IOTA 1.536 · ₿ 0.00183879",
    -- As seis habilidades (base «Minhas habilidades»; escala 0..10).
    skills = {
      { name = "INTELIGÊNCIA", value = 9 },
      { name = "SHAPE",        value = 8 },
      { name = "DISCIPLINA",   value = 8 },
      { name = "CONCENTRAÇÃO", value = 7 },
      { name = "CARISMA",      value = 7 },
      { name = "CALMA",        value = 6.5 },
    },
    -- Títulos GameFlow: os já conquistados e os ainda por conquistar.
    titles        = { "EXECUTOR PRODUTIVO", "RATO DE ACADEMIA" },
    titles_locked = { "LEITOR SÁBIO", "MONGE DIGITAL", "CAÇADOR DE RECOMPENSAS", "MESTRE ESTÓICO" },
  },

  -- ── AS MISSÕES DO DIA (a rotina da base ✅ Tarefas; horas locais) ─────────
  -- Cada missão é também um ALARME em potência (o organismo dispara aviso à
  -- hora marcada, estando o alarme armado). O id é a chave do estado.
  quests = {
    { id = "levantar", time = "08:00", name = "🛌 Levantar",          block = "MANHÃ", xp = 15 },
    { id = "estudar1", time = "08:30", name = "📚 Estudar",           block = "MANHÃ", xp = 25 },
    { id = "brt1",     time = "10:00", name = "📚 Estudar no BRT",    block = "MANHÃ", xp = 20 },
    { id = "almoco",   time = "15:00", name = "📚 Estudar no almoço", block = "TARDE", xp = 20 },
    { id = "academia", time = "21:20", name = "💪 Academia",          block = "NOITE", xp = 40 },
    { id = "brt2",     time = "22:30", name = "📚 Estudar no BRT",    block = "NOITE", xp = 20 },
    { id = "estudar2", time = "23:00", name = "📚 Estudar",           block = "NOITE", xp = 25 },
    { id = "leitura",  time = "01:00", name = "📖 Ler um livro/PDF",  block = "NOITE", xp = 30 },
  },

  -- ── OS HÁBITOS DIÁRIOS (base 💎 Hábitos: as seis colunas de checkbox) ────
  habits = {
    { id = "foco",    name = "⏳ Trabalho focado", xp = 15 },
    { id = "projeto", name = "💻 Projeto Pessoal", xp = 15 },
    { id = "dieta",   name = "🍎 Dieta",           xp = 15 },
    { id = "treino",  name = "💪🏻 Treino",          xp = 15 },
    { id = "estudo",  name = "📚 Estudo",          xp = 15 },
    { id = "leitura2", name = "📕 Leitura",        xp = 15 },
  },

  -- ── AS ÁREAS DA VIDA (as duas Centraes de Controle) ──────────────────────
  -- O clique abre a página do Notion no navegador (xdg-open).
  areas = {
    { name = "TRABALHO",   emoji = "💼", url = "https://app.notion.com/1121bfcd0cb481b6a34ae0f5f5b9cd89" },
    { name = "FINANÇAS",   emoji = "💰", url = "https://app.notion.com/1121bfcd0cb481b1ab5fe5e027c04e2b" },
    { name = "METAS",      emoji = "🎯", url = "https://app.notion.com/1121bfcd0cb48139b952d424bc927c7c" },
    { name = "CONQUISTAS", emoji = "🏆", url = "https://app.notion.com/1121bfcd0cb48191b473d2461d9fcb6d" },
    { name = "IDEIAS",     emoji = "📝", url = "https://app.notion.com/1121bfcd0cb4810187d7c8e8b0d28f30" },
    { name = "ASSINEAI",   emoji = "🤖", url = "https://app.notion.com/1121bfcd0cb481d892e2cf7d44e5665d" },
    { name = "BIBLIOTECA", emoji = "📚", url = "https://app.notion.com/1121bfcd0cb481f0a29bedda50c79f17" },
    { name = "CURSOS",     emoji = "🎓", url = "https://app.notion.com/1131bfcd0cb480a7bbd7e1071f398812" },
    { name = "FACULDADE",  emoji = "🏛️", url = "https://app.notion.com/1b01bfcd0cb48159b055c9088b2f3658" },
    { name = "DWITH",      emoji = "⚡", url = "https://app.notion.com/1c71bfcd0cb480cc956acecdec4493d9" },
    { name = "TREINO",     emoji = "🏋️", url = "https://app.notion.com/1121bfcd0cb481588f74e03edd868f85" },
    { name = "DIETA",      emoji = "🥗", url = "https://app.notion.com/1121bfcd0cb481fe90ead89a41d9c380" },
    { name = "CASA",       emoji = "🏠", url = "https://app.notion.com/1121bfcd0cb48190b745f3662e2a09d2" },
    { name = "COMPRAS",    emoji = "🛒", url = "https://app.notion.com/1121bfcd0cb481a0a288cdb1a9852450" },
    { name = "VIAGENS",    emoji = "✈️", url = "https://app.notion.com/1121bfcd0cb481aaa379ebe9907682de" },
    { name = "FILMES",     emoji = "🎬", url = "https://app.notion.com/1121bfcd0cb48114b52ee04e4d348ff8" },
  },

  -- ── A LOJA DE RECOMPENSAS (custo em moedas IOTA; ordem crescente) ────────
  shop = {
    { name = "ÓCULOS IBIRAPUERA",     cost = 149 },
    { name = "CALÇA CARGO GREY KAW",  cost = 172 },
    { name = "HIDRA PURE",            cost = 197 },
    { name = "CALÇA URBAN TACTICAL",  cost = 229 },
    { name = "GTS8",                  cost = 299 },
    { name = "CALÇA TÁTICA",          cost = 349 },
    { name = "MOCHILA ELITE OUTDOOR", cost = 395 },
    { name = "BARBERPRO",             cost = 397 },
    { name = "COTURNO TÁTICO",        cost = 494 },
    { name = "VOIDRUNNER",            cost = 549 },
    { name = "NIKE ALPHAFLY 3",       cost = 1975 },
  },
}
-- ══════════════════════════════════════════════════════════════════════════
--   Da lavra do eminente Doutor BRAGA US, Professor de Sciências Mathemáticas
--   e Geómetra desta Casa. Manuscripto lavrado no Anno da Graça de MDCCCXCVIII.
--                                                          — Braga Us ✒
-- ══════════════════════════════════════════════════════════════════════════
