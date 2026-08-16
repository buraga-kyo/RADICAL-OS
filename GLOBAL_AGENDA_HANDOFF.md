# Handoff — GLOBAL AGENDA

Atualizado em 16/08/2026, após pedido de parada do operador.

## Project

- GitHub Project: `bragaus/projects/3`.
- Concluídas e encerradas: #11–#18.
- #19 permanece `In Progress`.
- #20 permanece `In Progress`.
- #21–#35 e a meta #10 permanecem por fazer.

## Ponto exato

### #19 — personagem VIS

- Arte original e seis expressões estão em
  `~/Documentos/airi/apps/stage-tamagotchi/src/renderer/public/assets/vis/`.
- Ator autoral provisório foi integrado e provado ao vivo em 3440×1440.
- Prova local: `/tmp/vis-autoral-live.png`.
- Falta o modelo Cubism legítimo: PSD em camadas, rig e exportação `.moc3`.
- O Cubism Editor oficial só suporta Windows/macOS. Não reutilizar rig/texturas
  de Hiyori e não chamar PNG estático de Live2D.

### #20 — diálogo textual

Concluído:

- `src/scripts/vis_dialogue.py`: ponte assíncrona para Ollama;
- `src/tools/dialogo_vis.lua`: histórico do LLM e política de segurança;
- `src/molecules/dialogo_valhalla.lua`: superfície presentacional;
- `src/tools/editor_linha.lua`: edição Unicode de uma linha;
- `src/tools/texto_progressivo.lua`: revelação progressiva;
- `src/tools/historico_dialogo.lua`: quatro linhas visíveis;
- `src/organisms/sala_valhalla.lua` aceita a nova superfície.

Falta, nesta ordem:

1. criar o organismo que liga teclado, histórico, revelador e `dialogo_vis`;
2. ativar a entrada por tecla somente na tag GLOBAL AGENDA;
3. montar o organismo em `global_agenda.lua` e desmontá-lo em `destroy()`;
4. provar entrada, resposta, erro, latência e confirmação no Xephyr;
5. fechar #20 e mover o item para `Done`.

## Provas já verdes

- `awesome -k rc.lua`;
- `vue-tsc --noEmit` no `stage-tamagotchi`;
- lint automático do AIRI;
- teste isolado do diálogo e consulta real `deepseek-r1:8b` (`XP 300`);
- VIS: `864,71 576×740`, `ontop=false`, oculta fora da GLOBAL AGENDA.

Não versionar no AIRI: `pnpm-lock.yaml` modificado e `.claude/` não rastreada;
ambos já pertenciam ao worktree do operador.
