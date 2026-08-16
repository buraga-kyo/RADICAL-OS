#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════════════
#  DA EXTRACÇÃO DO ROSTO DA VIS — src/scripts/vis_art.sh
#  Da penna do Doutor Braga Us, Geómetra desta Casa.
#
#  Colhe do artbook do VA-11 HALL-A os quatro retratos de expressão da
#  barwoman e os reduz á grade de pixel, para que sirvam de rosto á VIS na
#  área de trabalho GLOBAL AGENDA.
#
#  § I. DA FONTE. O artbook é um digitalizado a 300 pontos por pollegada
#  (NAPS2), de vinte e quatro folhas. A folha SETE traz a ficha de JILL
#  STINGRAY: arte de corpo inteiro á esquerda e, ao pé da columna direita,
#  uma tira com QUATRO retratos. A imagem embutida mede 2777 x 1956.
#
#  § II. DAS MEDIDAS, colhidas por medição e não por suposição:
#    · o painel dos retratos occupa x 1413..2757, y 1410..1955;
#    · os quatro rostos têm por centro x = 1508, 1837, 2166, 2495 —
#      passo constante de 329 pixels (detectado por columnas de tom de pele,
#      pois nem cabelo nem fundo se distinguem por luminância: ambos são
#      escuros, e a detecção ingénua por brilho falha);
#    · a cellula de cada retrato principia em x = 1421 + 329 i, y = 1412,
#      e mede 300 x 480.
#
#  § III. DO FUNDO. NÃO se remove. Tentou-se o chroma-key (floodfill dos
#  quatro cantos com tolerância de 22 centésimos) e o resultado foi a
#  dissolução do cabello: a cabelleira da personagem tem o MESMO valor do
#  fundo do painel, donde a máscara a devora e resta um rosto a flutuar sem
#  cabeça. Conserva-se, pois, o rectângulo — que é, aliás, a convenção do
#  próprio jogo, onde o retrato assenta sobre o balcão e não recortado.
#  Quem carrega o ESTADO é o anel de néon da moldura, não o fundo.
#
#  § IV. DA REDUÇÃO. Reduz-se a metade com filtro PONTO (jámais Lanczos, que
#  interpola e embaça o pixel), e quantiza-se a 32 côres — o que devolve as
#  chapadas originaes e varre de uma vez o ruído do papel e o artefacto do
#  JPEG. Ao cabo, aparam-se tres pixels de cada flanco, onde o digitalizado
#  deixa a orla branca da folha.
#
#  Uso:  src/scripts/vis_art.sh [caminho-do-pdf]
#  Saída: src/assets/vis/{neutra,sorriso,sem_graca,dormindo}.png  (144x232)
#
#  ADVERTÊNCIA: obra alheia, de uso ESTRICTAMENTE pessoal. Os PNGs vivem no
#  repositório privado do operador e não se publicam em parte alguma.
# ══════════════════════════════════════════════════════════════════════════
set -euo pipefail

PDF="${1:-$HOME/Documentos/va11artbooken.pdf}"
RAIZ="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
DESTINO="$RAIZ/src/assets/vis"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

[ -r "$PDF" ] || { echo "vis_art: artbook não legível em $PDF" >&2; exit 1; }
command -v pdfimages >/dev/null || { echo "vis_art: falta pdfimages (poppler-utils)" >&2; exit 1; }
command -v convert   >/dev/null || { echo "vis_art: falta convert (ImageMagick)" >&2; exit 1; }

mkdir -p "$DESTINO"

# § I — a folha sete, na sua resolução nativa
pdfimages -j -f 7 -l 7 "$PDF" "$TMP/folha"
FONTE="$TMP/folha-000.jpg"
[ -s "$FONTE" ] || { echo "vis_art: a folha 7 não rendeu imagem" >&2; exit 1; }

# § II/IV — as quatro cellulas, na ordem em que se acham na tira
NOMES=(neutra sorriso sem_graca dormindo)
for i in 0 1 2 3; do
  x=$(( 1421 + i * 329 ))
  convert "$FONTE" \
    -crop "300x480+${x}+1412" +repage \
    -resize 50% -filter point \
    -colors 32 \
    -crop "144x232+3+4" +repage \
    "$DESTINO/${NOMES[$i]}.png"
done

printf 'vis_art: %s\n' "$DESTINO"/*.png
