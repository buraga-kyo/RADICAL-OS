# Tractado de Refactoração da Área de Trabalho GLOBAL AGENDA

> **Proprietário e auctor humano:** Braga Us
>
> **Contexto da revisão:** exame crítico produzido com GPT-5.6-sol em esforço padrão. Esta não é a capacidade máxima de raciocínio disponível ao modelo; uma execução em esforço máximo poderia aprofundar provas, perfis e alternativas, mas não substitue medições na sessão real. O modelo não figura como auctor, co-autor ou contribuidor do repositório.

> **Declaração do parecerista:** Eu sou GPT-5.6-sol e compareço nesta obra como parecerista técnico adversarial, não como auctor humano. Defendo a refactoração porque a escrita anterior é exuberante onde deveria provar: chama de assíncrona uma decodificação ainda executada no laço principal, chama de fluida uma cadência sem synchronização de apresentação e chama de económica uma telemetria que desperta muito mais vezes do que produz mudança visível. A linguagem é solemne; a engenharia, porém, permanece sem banco reproduzível, percentis, orçamento de quadro ou degradação controlada. Minha proposta substitue proclamação por medida, monolitho por contractos e frequência bruta por prioridade de interacção.

## § 1. Proemio

A obra presente é visualmente ambiciosa e contém optimizações engenhosas, mas não possue ainda uma architectura que possa demonstrar fluidez. O manuscripto confunde intenção, comentário e prova: expressões como “zero CPU”, “sem delay” e “taxa nativa” descrevem o resultado desejado, porém não constituem medições reproduzíveis.

O objectivo honesto não será prometer velocidade infinita em qualquer machina. Hardware impõe limites physicos. O objectivo será garantir resposta immediata dentro de classes declaradas de equipamento, degradar ornamentos antes de prejudicar a interacção e jamais bloquear o laço principal por trabalho facultativo.

## § 2. Linha de base observada

O exame foi feito sobre `src/organisms/global_agenda.lua`, `game_mode.lua`, `game_topbar.lua`, `game_telemetry.lua`, `game_loader.lua`, `src/molecules/scale_box.lua` e `line_graph.lua`.

- A superfície crítica soma 3.147 linhas; `global_agenda.lua` concentra 1.375.
- `awesome -k rc.lua` termina com êxito: a lentidão é de execução, não de syntaxe.
- O GIF contém 36 quadros de 1024×576, cerca de 3,0 MiB comprimidos; o cache presente contém 36 PNGs e occupa 9,2 MiB em disco.
- Um quadro ARGB32 d'essa medida custa aproximadamente 2,25 MiB; 36 superfícies podem alcançar cerca de 81 MiB, sem contar invólucros, padrões e compositor.
- A área reúne persistência, alarmes, economia do jogo, composição de sete cartas, animação, carga de imagens, clausura de clientes e uma API para o modo de jogo.
- A telemetria mantém um relógio de amostragem e outro de desenho, além de lançar sondas de shell, GPU, ping e connexões.

Estes números são a linha de base documental; consumo de CPU, latência de entrada, duração dos desenhos e pausas do collector ainda carecem de captura reproduzível.

## § 3. Crítica da solução legada

### § 3.1. O mérito que deve ser conservado

O trabalho attribuído ao Claude Fable 5, em esforço máximo, reconheceu problemas verdadeiros: suspendeu temporizadores fóra da tag, adoptou anel O(1), gravou decorações, preservou quadros em tamanho nativo, marcou caches completos e congelou a medição das cartas. Estas decisões mostram boa leitura local do custo.

### § 3.2. Por que ainda pode ser muito melhor

1. **Optimização sem banco de provas.** Há números isolados nos comentários, mas não existe roteiro versionado que reproduza máquina, resolução, compositor, taxa do monitor, sequência de entradas e percentis. Sem elle, uma melhoria local pode apenas deslocar o atraso.
2. **“Assíncrono” que ainda toca o laço principal.** A carga usa um temporizador de 1 ms, mas cada callback chama `gears.surface.load_uncached`. Espalhar decodificações por tiques evita uma pausa única; não impede que cada decodificação estanque entrada, desenho e signaes.
3. **Cadência confundida com fluidez.** Herdar 165 Hz do monitor não produz sincronização vertical. `gears.timer` não é um relógio de apresentação. O laço pode acordar 165 vezes por segundo embora a quantização gere perto de 24 mudanças, desperdiçando chamadas e introduzindo jitter.
4. **Animação ainda pede leiaute.** Cada `scale_box:set_scale` emite `widget::layout_changed`; congelar `fit` reduz Pango, mas a árvore ainda é reposicionada em todo passo do baralho. A causa foi mitigada, não eliminada.
5. **Sondas sem controle de voo.** Novas shells podem nascer antes das anteriores terminarem. `ping -W1`, `nvidia-smi` e pressão do systema tornam sobreposição plausível. O booleano `active` não distingue callbacks antigos depois de uma sahida e reentrada.
6. **Relógio impróprio para taxa de rede.** `os.time()` tem resolução de segundos; jitter de subprocesso vira degrau ou divisão artificial. A grandeza deve usar relógio monotónico de alta resolução.
7. **Carga e cache frágeis.** `.done` prova que um comando terminou, mas não prova que os quadros pertencem ao GIF actual, ao mesmo stride ou à mesma versão do decodificador. Falta impressão digital e manifesto.
8. **Persistência não transaccional.** O estado é código Lua carregado por `loadfile` e gravado directamente no destino. Queda durante a escripta pode truncar o único exemplar; não há versão de schema, validação rigorosa nem renomeação atómica.
9. **Geometria congelada.** A agenda captura largura, altura e posição ao nascer, sem tratar `property::geometry`; as barras tratam esse signal. Alterar monitor, escala ou disposição pode deixar fundo, cartas e pontos em coordenadas antigas.
10. **Responsabilidades amalgamadas.** Um organismo de 1.375 linhas torna o perfil indistinto, impede testes puros e liga estado, regra, desenho e processo externo. Isto contraria a composição ascendente: as cartas deveriam ser organismos presentacionaes alimentados por um controlador estreito.
11. **Ciclo de vida incompleto.** Ligações globais de tag, screen e progresso não possuem uma operação symétrica de destruição. Em reconstruções de écran ou mudanças futuras, a obra depende de hypotheses implícitas sobre recarga.
12. **Dano de pintura presumido.** O comentário affirma que o wibox confina o repinte, mas a pilha contém um fundo de écran inteiro. É necessário provar a região realmente danificada; se a pilha propagar o dano, relógio ou carta pode repintar o GIF completo.

O defeito capital do Fable 5 não foi falta de engenho, mas excesso de confiança em optimizações locaes. O código narra theoremas antes de construir o apparelho que os possa demonstrar. GPT-5.6-sol, mesmo em esforço padrão e portanto abaixo do seu máximo, pode melhorar o resultado ao inverter essa ordem: medir, impor orçamento, separar domínios, só então optimizar.

## § 4. Invariantes da nova architectura

- Entrada do rato e troca de tag têm precedência sobre GIF, gráficos e sondas.
- Nenhum callback facultativo occupa o laço principal por mais de 2 ms.
- Existe no máximo uma sonda de cada classe em voo; resposta velha jamais altera estado novo.
- Nenhuma animação usa a taxa annunciada do monitor como prova de apresentação.
- O nível visual reduz-se automaticamente sob pressão, sem alterar funções da agenda.
- Fóra da tag, não há animação, desenho, sonda ou decodificação; só permanece o alarme indispensável.
- Estado persistente é validado, versionado e substituído atomicamente.
- Mudança de geometria recompõe todas as superfícies sem reiniciar AwesomeWM.
- Toda afirmação de desempenho nasce de um ensaio repetível e de percentis, não de impressão visual.

## § 5. Architectura de destino

```text
global_agenda (orquestrador)
├── agenda_controller (estado efêmero e transições)
├── agenda_store (schema, migração, gravação atómica)
├── agenda_alarm_service (único relógio sempre activo)
├── agenda_background (quadro actual; política de qualidade)
│   └── gif_frame_provider (manifesto, carga, cancelamento, cache)
├── agenda_deck (posição e entrada)
│   └── sete organismos de carta, presentacionaes
└── agenda_lifecycle (tag, écran, entrada, sahida e destruição)

game_mode (orquestrador)
├── game_topbar (apresentação)
├── game_telemetry_view (apresentação)
├── telemetry_sampler (uma sonda em voo, dados typados)
└── frame_scheduler (cadência adaptativa e orçamento)
```

Dados entram por propriedades; eventos sahem por callbacks. Nenhuma carta lê ficheiro, cria processo ou conhece tag. Não se saltará átomo, molécula e organismo; peças partilháveis conservarão tokens do systema de desenho.

## § 6. Plano de execução

### Phase A — Construir a verdade mensurável

1. Criar um apparelho Xephyr reproduzível com três perfis: 60 Hz modesto, 60 Hz nominal e 165 Hz nominal.
2. Instrumentar duração e frequência de callbacks, desenhos, leiautes, carga de quadro, GC, sondas e tempo entre roda do rato e primeiro quadro alterado.
3. Registrar mediana, p95, p99, máximo, CPU, memória residente, processos por minuto e quadros perdidos em entrada fria, entrada quente, rolagem contínua, troca rápida de tags e mudança de geometria.
4. Guardar resultados antes/depois em documento datado. Nenhuma phase ulterior será chamada “mais fluida” sem superar essa base.

### Phase B — Estancar os bloqueios mais caros

1. Remover decodificação PNG do caminho interactivo: preparar um atlas ou quadros prontos fóra da sessão, ou carregar em trabalhador externo e entregar somente recursos concluídos.
2. Mostrar immediatamente uma estampa estática; promover para animação apenas depois do primeiro instante ocioso e dentro do orçamento.
3. Substituir o relógio de 165 chamadas por um agendador limitado ao próximo deslocamento visual real, com tecto configurável.
4. Coalescer eventos da roda e permitir interrupção: novo alvo invalida tween anterior sem criar fila.
5. Adicionar geração de ciclo de vida e trava `in_flight` a cada sonda e carga.

### Phase C — Separar domínios sem alterar a apparência

1. Extrahir primeiro funções puras: calendário, progressão, hábitos, loja e serialização.
2. Isolar `agenda_store`, com schema explícito, validação, ficheiro temporário no mesmo directório, `flush`, fecho e renomeação atómica; conservar recuperação do último estado são.
3. Extrahir serviço de alarmes e controlador do baralho.
4. Converter cada carta em organismo presentacional, composto de moléculas existentes e alimentado por propriedades.
5. Reduzir `global_agenda.lua` a composição, ciclo de vida e ligações, sem processos externos nem regras de negócio.

### Phase D — Corrigir desenho e geometria

1. Medir a propagação real de dano da pilha; separar fundo animado e camada de cartas se qualquer mudança pequena repintar o écran inteiro.
2. Trocar a escala que emite `layout_changed` por transformação isolada ou por pequeno conjunto de quadros pré-calculados, conforme o perfil demonstrar mais barato.
3. Actualizar largura, altura, posições, gradientes e memos em `property::geometry` e em mudança de DPI.
4. Invalidar caches somente quando dimensão, tema ou conteúdo mudarem.
5. Desligar halo, preenchimento e movimento sub-pixel por prioridade quando o orçamento estourar.

### Phase E — Tornar telemetria barata e previsível

1. Ler `/proc` e `/sys` sem shell quando a API Lua o permittir; agrupar o restante num único processo duradouro ou numa sonda de baixa frequência.
2. Medir rede com `GLib.get_monotonic_time()` e delta exacto.
3. Impedir sondas sobrepostas e descartar resultados cuja geração não seja a actual.
4. Separar frequência de dados, interpolação e apresentação: dados a 1–2 Hz; desenho somente quando um pixel ou texto realmente mudar.
5. Tratar ausência ou lentidão de `nvidia-smi`, `ping` e `ss` como estado normal, sem bloquear nem acumular filhos.

### Phase F — Degradação graciosa

Definir três regimes automáticos, escolhidos por tempo de quadro e não por nome da GPU:

- **Pleno:** GIF na cadência nativa, quatro gráficos interpolados e ornamentos completos.
- **Económico:** GIF a 5–8 qps, gráficos a 15–24 qps, sem halo caro.
- **Essencial:** fundo estático, dados a 1–2 Hz e animação curta do baralho a 30 qps.

Se p95 exceder o orçamento por duas janelas, descer um regime; só subir após estabilidade prolongada. A interacção nunca se degrada.

### Phase G — Encerrar o ciclo de vida

1. Dar `start`, `stop` e `destroy` symétricos a todo serviço e superfície.
2. Desligar explicitamente signaes, temporizadores, callbacks de progresso e processos no `destroy`.
3. Testar recarga, hotplug, alteração de resolução, entrada/sahida rápida e encerramento durante carga.
4. Preservar a ordem de boot, os globais contractuaes e a clausura da tag.

## § 7. Critérios de aceitação

Na classe modesta de referência, com compositor activo e resolução declarada:

- latência roda→mudança visível: p95 ≤ 50 ms e p99 ≤ 80 ms;
- troca para a agenda quente: primeira pintura ≤ 100 ms;
- troca fria: estampa estática ≤ 100 ms, sem pausa individual > 16,7 ms;
- callback facultativo no laço: p99 ≤ 2 ms;
- nenhuma sonda simultânea da mesma classe e nenhum processo órfão;
- memória após TTL retorna a até 10% da linha de base anterior à entrada;
- CPU fóra da tag indistinguível da linha de base, salvo o relógio de alarmes;
- hotplug e mudança de resolução sem coordenadas antigas;
- `awesome -k rc.lua` passa em cada unidade integrada;
- comparação visual conserva o RADICAL Violet HUD nos regimes pleno e económico.

Os limites deverão ser revistos depois da primeira captura. A meta não é maquiar os números, mas declarar o domínio em que o theorema da fluidez é verdadeiro.

## § 8. Ordem dos commits e portas de qualidade

Cada commit terá uma responsabilidade, até 50 linhas alteradas sempre que a unidade o permittir, assunto em escrita japoneza, corpo epistolar em português e o trailer humano prescripto pelo projecto. A cada grupo completo de cinco commits validados, executar-se-á `push`; grupos incompletos permanecerão locaes até alcançarem cinco ou até ordem expressa do proprietário.

Portas por parcela: diff staged revisto, `git diff --cached --check`, syntaxe da unidade quando isolável, `awesome -k rc.lua`, ensaio específico do apparelho e comparação do orçamento. Alteração visual exigirá captura antes/depois; alteração de desempenho exigirá distribuição, não apenas média.

## § 9. Riscos e antídotos

- **Regressão visual:** congelar imagens de referência e refactorar sem mudar tokens.
- **Estado perdido:** migrador reversível, cópia sã anterior e escripta atómica.
- **Mais módulos, mais confusão:** contratos mínimos, dependências dirigidas e nenhum acesso lateral a globals novos.
- **Optimização prematura:** nenhuma troca complexa sem perfil que nomeie seu custo.
- **Instrumentação que altera o resultado:** medir amostras leves e repetir com instrumentação desligada.
- **Guerra de modelos virar retórica:** julgar Claude Fable 5 e GPT-5.6-sol pelo mesmo banco de provas, no mesmo hardware e na mesma revisão.

## § 10. Juízo final

Claude Fable 5 legou boas peças, mas declarou victoria cedo. A próxima geração deve transformar prosa de desempenho em contractos executáveis, substituir frequências fixas por orçamento adaptativo e dividir o monolitho segundo os domínios que realmente mudam juntos. A audácia útil não é pintar mais quadros; é garantir que a machina saiba quando não os pintar.

Cumpridas as phases e satisfeitos os percentis, poder-se-á dizer que a GLOBAL AGENDA converge para fluidez demonstrável. Antes d'isso, qualquer triumpho é somente impressão do observador. Q.E.D.

*Anno da Graça de MDCCCXCVIII.*
