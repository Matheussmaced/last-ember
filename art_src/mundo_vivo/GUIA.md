# Pacote "mundo vivo" para o LAST EMBER

Objetivo do dono do jogo: o jogo inteiro com a cara do vídeo `referencia/mundo_vivo.mp4` (e da versão ao vivo `referencia/mundo_vivo.html`): mesmos sprites animados, mesma ambientação, mesmos biomas, "mais cheio de vida". É troca de arte, animação e ambiente. Regras, balanceamento, saves e interface não mudam.

## Formato
Toda folha tem 24 quadros, 6 colunas x 4 linhas, fundo transparente, ciclo sem salto (`hframes = 6`, `vframes = 4`). Os quadros não têm espaço entre si. Os JSON trazem `w`, `h` (um quadro) e `x`, `y` (ponto do quadro que fica na origem do nó, igual ao `scenery.json` do jogo).

| Pasta | Conteúdo | Tamanho |
|---|---|---|
| `cenario/` + `scenery_anim.json` | construções, torres nível 1 a 10, natureza, objetos, com os MESMOS ids de `assets/scenery` | 1 px = 1 px do jogo (escala 1) |
| `cenario/*_lit.png` | só a luz (janelas, fogo, magia), com os mesmos quadros; use onde `lit` for true | igual |
| `cenario/*_tower_lvN_attack.png` | disparo da torre; o tiro sai no quadro 12; mesma caixa e origem da folha parada | igual |
| `unidades/` + `units_anim.json` | herói, 8 moradores, montarias, 14 monstros (2 variantes), 10 chefes | dobro do pixel do jogo: usar `scale = 0.5` |
| `chao/ground.png` | atlas do chão 1408x128, 11 pisos na ordem do enum `T`, sem emenda: substitui `assets/ground.png` | escala 1 |
| `referencia/` | vídeo, versão ao vivo e o código dela | |

- `novo_ponte`, `novo_ovelha`, `novo_galinha`, `novo_pato`: não existiam no jogo.
- `idle` em `units_anim.json` é o quadro com os pés juntos, para quando a unidade está parada.
- Chefes: `*_walk` e `*_attack` têm caixas diferentes, mas o `x`,`y` de cada um já alinha os pés. O golpe acerta no quadro 12.
- Chefes novos: `slime_king`, `spider_queen`, `ancient_ent`, `hydra`, `infernal_minotaur`, `frost_titan`. Os antigos têm os ids do jogo (`black_knight`, `dragon`, `elder_golem`, `lich`).
- Velocidade: cenário 12 qps; andar conforme a distância percorrida (um ciclo de 24 quadros a cada ~29 px do jogo para pessoas, ~45 para montarias e chefes médios, ~55 para cavaleiro e dragão); ataque de torre 24 qps; ataque de chefe 19 qps.

## Atenção
1. As unidades só têm vista de frente olhando para a direita (esquerda = `flip_h`). O jogo tem costas (`FRAMES.back`) e 5 ângulos de montaria. Mantenha as costas e os outros ângulos atuais quando a unidade sobe, e compare o tamanho das duas para não haver salto.
2. `explorer_walk` é UMA aparência. As 18 aparências, as cores trocáveis e as roupas de ofício dos moradores não podem se perder: onde não houver folha nova, continua o `body.gdshader`.
3. Os 14 monstros vêm em 2 variantes; o jogo sorteia `variant` entre os quadros da folha antiga. Passe a sortear entre as folhas `_1` e `_2`.
4. As folhas novas não têm quadro de ataque para monstros comuns nem para moradores: mantenha o avanço do corpo (`strike`) e as ferramentas atuais por cima.
5. `Db.dress`, `SceneryStreamer` (com pool), `Building.refresh`, miniaturas da interface, `tools/export_sheets.gd` e os testes supõem um quadro por textura. O ideal é um ponto central (por exemplo em `Db.dress`) que entenda as folhas animadas.
6. Centenas de árvores animadas: um relógio só, trocando `frame` apenas do que está na tela, com atraso por célula (hash) para não balançarem juntas. Medir o desempenho antes e depois.
7. `quarry` nova é a mina, `barracks` é o salão, `mushroom` é o arbusto florido, `rail_x`/`rail_z` são as muretas, `iron` é o minério de cobre (alaranjado). Confira se cada um continua legível no papel que tem.
8. Penhascos altos (`cliff_*_2`) e ícones não têm versão nova: continuam os atuais.

## Ambientação (de onde copiar)
- **Dia e noite:** `desenho.js`, tabela `AMB` (amanhecer, dia, pôr do sol, noite) e as luzes pontuais: lampiões, janelas, fogueira, cristais, lava, torres mágicas, chefes. No jogo, `World._update_light`, `Building.set_glow` e `PointLight2D`.
- **Água:** `terra.js`, bloco dos quadros do líquido: tons por profundidade, riscos de luz correndo, espuma na margem e barranco. No jogo, `ground.gdshader`.
- **Biomas** (`ambiente` e `vaga` em `desenho.js`): neve caindo nos Picos Gelados; brasas subindo e rachaduras de lava nas Terras Profanas; névoa no pântano e nas terras sombrias; folhas ao vento e borboletas de dia; vaga-lumes à noite; brilho azul-esverdeado no Bosque de Cristal; palmeiras e cactos nas dunas. A densidade e a mistura da vegetação estão em `veg` e `dens` no `mapa.js`.
- **Vida:** sombras de nuvem, bandos de pássaros, morcegos à noite, ovelhas e cavalos perto da fazenda, galinhas entre as casas, patos e peixes na água, balõezinhos de conversa (`balao`), fumaça das chaminés (já nas folhas).
- **Combate** (`motor.js`): projéteis por tipo de torre, explosão, gelo no chão, anéis de impacto, moedas saltando, clarão à noite, tremor leve, morte dos chefes.
