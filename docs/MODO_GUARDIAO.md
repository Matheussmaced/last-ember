# Modo "Guardião da Brasa" (tower defense de rota)

Um modo à parte, com começo, meio e fim curtos (15 a 25 minutos por fase). Os monstros seguem uma rota fixa até
a **Última Brasa**, um cristal que guarda o fogo do reino. Cada monstro que chega apaga um pouco dela.

## Laço de jogo
1. Escolhe o mapa e a dificuldade (cada combinação dá uma recompensa diferente).
2. Antes de cada onda: constrói, melhora ou vende torres com o ouro da fase.
3. "Chamar onda" começa a próxima. Chamar antes do fim da anterior dá ouro extra (risco x recompensa).
4. Ao fim das 15 ondas (a última traz o chefe do mapa) a fase é vencida e rende **brasas**.
5. As brasas compram **talentos permanentes** do modo, que mudam o jeito de montar a defesa.

## O que diferencia
- **Torres com papéis claros**, cada uma com 4 níveis e um poder novo a cada nível:
  - **Arqueiros** são baratos e rápidos; ganham disparo duplo, depois flechas que furam armadura, depois três flechas.
  - **Balista** tem alcance longo, mata alvos grandes e fura armadura; atordoa e depois dispara dois dardos.
  - **Gelo** deixa lento em área; a área cresce, depois a lentidão aumenta, e por fim congela de vez em quando.
  - **Fogo** queima com o tempo; a queima dura mais, a área cresce, e no fim vira fogo de dragão.
  - **Canhão** causa dano em área, mas não acerta voadores; fica mais forte, atordoa e por fim dispara dois tiros.
  - **Magos** causam dano mágico, que ignora armadura; a explosão cresce, depois deixa lento, e por fim ricocheteia em três alvos.
  - **Raios**, **Veneno**, **Vento** e **Estandarte**: as quatro torres novas (ver "Torres e mecânicas de torre").
- **Monstros com contra-jogo**:
  - armadura pede Balista ou Magos;
  - voadores seguem a estrada pelo alto e o Canhão não os acerta (só o Morcego Rasante corta caminho em linha reta);
  - slimes se dividem;
  - 10 monstros próprios do modo e chefes com fases (ver "Mundos, mapas e monstros").
- **Talentos permanentes** (8 talentos, 3 níveis cada) pagos com as brasas ganhas nas fases.
- **20 mapas únicos em 5 mundos**: rota, terreno, entradas, pontes, clima e altares próprios (ver abaixo).

## Mundos, mapas e monstros
Conteúdo em `scripts/guardiao/guardiao_maps.gd` (mundos, mapas, climas, altares) e
`scripts/guardiao/guardiao_foes.gd` (monstros novos e fases dos chefes). As ilhas dos mundos 2 a 5 são
desenhadas por `tools/guardiao_worldgen.tscn` (`-- 2 3 4 5`), que grava `assets/guardiao/world_N.png` e o
`world_N.json` com a posição de cada região.

### Mundos e desbloqueio
- O mapa de mundo mostra uma ilha por vez; as setas no alto (ou Q/E, PgUp/PgDn) trocam de mundo.
- As regiões abrem em ordem: vencer uma (em qualquer dificuldade) abre a seguinte, também a primeira do mundo
  seguinte. Um mundo ainda trancado aparece escurecido, com o aviso "vença o mundo anterior".
- O progresso antigo continua valendo: os 3 mapas originais mantêm o id, e as estrelas salvas abrem o mundo 2.

| Mundo | Regiões | Bioma |
|---|---|---|
| 1. Reino da Brasa | Vale das Cinzas, Passo Gelado, Dunas do Rei | campo, neve, deserto |
| 2. Ermos Verdes | Bosque dos Anciões, Brejo das Brumas, Ninho da Teia, Cachoeira Rasa | floresta, pântano, rio |
| 3. Montanhas de Ferro | Mina Abandonada, Garganta do Vento, Geleira Partida, Fortaleza Cinzenta | rocha, neve, ruínas |
| 4. Terras Profanas | Cemitério dos Reis, Campo de Cinzas, Ponte de Obsidiana, Catedral em Ruínas | túmulos, cinzas, lava |
| 5. Coração de Cristal | Bosque de Cristal, Lago Espelhado, Deserto de Vidro, Portões do Rei, Trono das Cinzas | cristal, gelo, vidro, lava |

### Mapas
Cada mapa novo tem estrada própria (várias entradas, cruzamentos, rotas longas e curtas, bifurcações), terreno
do bioma, zonas onde não se constrói (lava, túmulos, ruínas, cristais, brejo), pontes de madeira sobre a água ou
de pedra negra sobre a lava, chefe próprio e ondas com os monstros da região. Destaques:
- **Bosque dos Anciões**: duas colunas, uma longa e uma curta, que se juntam perto da Brasa.
- **Brejo das Brumas**: a estrada é uma passarela sobre o brejo; neblina.
- **Ninho da Teia**: a estrada se divide em volta da clareira dos ovos e volta a se juntar.
- **Cachoeira Rasa**: um rio cortado por quatro pontes; chuva.
- **Mina Abandonada**: duas galerias que se cruzam no pátio.
- **Garganta do Vento**: uma volta inteira em torno da Brasa; ventania e Morcegos Rasantes.
- **Geleira Partida**: três trilhas de gelo para a mesma fenda; gelo na estrada.
- **Fortaleza Cinzenta**: dois portões que se juntam no pátio; noite.
- **Cemitério dos Reis**: túmulos onde não se constrói; neblina, espectros e necromantes.
- **Campo de Cinzas**: duas colunas de lados opostos; calor.
- **Ponte de Obsidiana**: um rio de lava cruzado três vezes; calor.
- **Catedral em Ruínas**: quatro corredores, um de cada lado, até a Brasa no altar.
- **Bosque de Cristal**: espiral com dois altares.
- **Lago Espelhado**: uma ponte comprida sobre o lago; chuva.
- **Deserto de Vidro**: duas estradas que se cruzam; calor e cavadoras.
- **Portões do Rei**: três entradas que viram uma só; noite.
- **Trono das Cinzas**: rota muito longa e outra curta; noite e calor; o Cavaleiro Negro e o Dragão chegam juntos.

### Climas (modificadores do mapa)
- **Chuva**: a queima do Fogo cai 40%; a lentidão do Gelo sobe 10%. Riscos de chuva na tela.
- **Neblina**: torres enxergam 15% menos longe, menos os Magos. Névoa passando sobre o mapa.
- **Estrada congelada**: monstros de chão andam 15% mais rápido. Neve caindo.
- **Calor**: a lentidão do Gelo cai 30%; o Fogo causa 20% mais dano. Fagulhas subindo.
- **Noite**: torres de dano físico enxergam 10% menos longe; a tela escurece e só a Brasa, as torres, os
  chefes e a lava iluminam.
- **Ventania**: Arqueiros e Balista ganham 0,6 de alcance; voadores ficam 20% mais lentos. Rajadas na tela.
Os valores exatos ficam em `GuardiaoMaps.adjust_tower` e `GuardiaoMaps.speed_mul`; a dica do quadro da
região e a tela de história mostram as regras de cada mapa.

### Altares (posições especiais)
Lajes com runas, de 2x2, em alguns mapas. A torre construída em cima ganha um bônus fixo, mostrado ao passar o
mouse: **Altar da Chama** (+30% de dano), **Altar do Vento** (+1 de alcance), **Altar do Tempo** (atira 20%
mais rápido). Ficam em pontos bons, mas não perfeitos, para pesar contra a melhor posição de cobertura.

### Monstros novos
Reaproveitam os desenhos do jogo com cor própria; cada um aparece a partir de uma onda fixa em cada região
(ícones e dica no quadro da região).
| Monstro | O que faz | Contra-jogo |
|---|---|---|
| Morcego Rasante | voa em linha reta até a Brasa, ignorando a estrada (linha tracejada vermelha) | torres perto da Brasa, que não sejam o Canhão |
| Xamã do Pântano | cura 8% da vida dos monstros por perto a cada 2,5 s | matar primeiro; Balista, Magos |
| Espectro Velado | nenhuma torre mira nele até entrar no alcance de uma torre mágica (Gelo, Fogo ou Magos); explosões em área o atingem | torres mágicas espalhadas pela rota |
| Sapador Goblin | desliga por 4 s a torre mais próxima, uma vez (ícone e arco de tempo sobre a torre) | torres espalhadas, matar longe delas |
| Aranha Cavadora | a cada poucos passos se enterra por 2 s; enterrada nada a atinge | lentidão e dano onde ela sai |
| Mãe-Aranha | grande e lenta; ao morrer solta 5 filhotes rápidos | dano em área perto do fim da rota |
| Tamboreiro Orc | aura que acelera 30% os vizinhos | matar primeiro, alcance longo |
| Necromante | ergue 2 esqueletos a cada 5 s (até 6) | matar cedo |
| Golem de Cristal | casca que ignora magia até levar 6 golpes físicos | Arqueiros e Balista antes dos Magos |
| Bárbaro Furioso | corre até 80% mais rápido quanto menos vida tem | golpes grandes: Balista e Canhão |

### Chefes com fases
Todo chefe muda de comportamento ao perder 1/3 e 2/3 da vida (aviso na tela e dica no quadro da região):
investida, escudo, congelar torres, raízes que prendem torres, cura, chamar morcegos, slimes, aranhas ou
esqueletos, ou véu de invisibilidade. O Trono das Cinzas traz um segundo chefe.

### Correção de ondas
Os traços de grupo das ondas (miúdo, blindado, veloz...) passaram a valer de fato ao nascer; antes os grupos
"miúdos" nasciam como monstros inteiros. Por isso a vida base de cada mapa (`"hp"`) foi reajustada.

## Torres e mecânicas de torre
Código: `scripts/guardiao/guardiao_towers.gd` (regras: torres novas, caminhos, sinergias, aura, prioridade de alvo),
`guardiao_towers_ui.gd` (ficha da torre e dica da loja) e `tools/generate_guardiao_towers.gd` (arte das torres novas,
gerada a partir das torres que já existiam: corpo recolorido, enfeite do topo trocado e efeito desenhado quadro a
quadro; 10 níveis, folha parada, disparo e camada de luz, em `assets/anim/scenery/guardiao_towers_anim.json`).

### Torres novas
| Torre | Custo | Nível 1 | Papel | Níveis 2 e 3 |
|---|---|---|---|---|
| **Raios** | 130 | 18 mágico a cada 1,4 s, alcance 3,5; salta em mais 2 inimigos (cada salto fere 80% do anterior) | grupos e **escudos** (cada salto gasta uma carga) | +1 salto; atordoa 0,25 s |
| **Veneno** | 100 | 3 mágico em área 0,7 + 1 carga de veneno (3/s por carga, 4 s, até 5 cargas) | dano que **acumula**; envenenado **não regenera** | até 7 cargas; Corrosão: tira 6 de armadura |
| **Vento** | 110 | 12 mágico em área 1,3 a cada 2 s, alcance 3,2, e **empurra 2,5 casas para trás** na estrada | **controle**: ganha tempo para as outras torres | empurra 3,2; área 1,7 e +1 empurrão |
| **Estandarte** | 120 | não ataca; torres a até 3,2 casas causam **+22% de dano** | **apoio** para quem junta torres | +12% de velocidade; +30% de dano e +0,3 de alcance |

- O Vento empurra cada monstro no máximo 4 vezes (5 com Redemoinho), somando todas as torres de Vento: empilhar
  ventos não trava a estrada. Chefes andam só 20% do empurrão.
- Dois Estandartes não somam: vale a melhor aura que alcança a torre. O Estandarte não fortalece outro Estandarte
  nem o Mercado.
- O veneno é mágico (a resistência a magia conta); a Praga e a Corrosão mexem na armadura só enquanto o monstro vive.

### Caminhos no nível 4
Ao melhorar do nível 3 para o 4, a ficha da torre mostra **dois botões**: cada um é um jeito de jogar. A tecla U
escolhe o caminho A. O caminho fica escrito na ficha ("Caminho: ...").
| Torre | Caminho A | Caminho B |
|---|---|---|
| Arqueiros | Três Flechas (três alvos) | Atiradores de Elite: 2 flechas, +60% de dano, +1 de alcance |
| Balista | Dois Dardos | Arpão Pesado: +80% de dano, atordoa 1 s |
| Gelo | Congelar a cada 4 disparos | Geada Eterna: lentidão de 70% em área 2,0, sem congelar |
| Fogo | Fogo de Dragão (queima +80%) | Napalm: área 2,2 e queima por 8 s |
| Canhão | Dois Tiros | Morteiro: +2,5 de alcance, área 1,8, +40% de dano, 15% mais lento |
| Magos | Corrente Arcana (3 ricochetes) | Desintegrar: sem área, +120% de dano num alvo |
| Raios | Tempestade: salta em até 6 | Raio Concentrado: não salta, dano x3,2, atordoa 0,5 s |
| Veneno | Praga: quem morre envenenado passa metade das cargas aos vizinhos | Toxina Concentrada: até 4 cargas, cada uma x2,2 |
| Vento | Ciclone: empurra 3,5 e atordoa 0,6 s | Vendaval Cortante: empurra 1,2, dano x5, sopra 30% mais rápido |
| Estandarte | Grito de Guerra: +40% de dano e +15% de velocidade | Caçada: +25% de dano, +12% de velocidade e +50% contra chefes e Blindados |

### Sinergias entre vizinhas
Duas torres são vizinhas quando os centros ficam a até 3,2 casas (encostadas, ou com uma casa de folga). Cada par
conta uma vez por torre. Na hora de construir, linhas verdes tracejadas ligam o lugar escolhido às torres com que
ele faria sinergia; com a torre escolhida, as linhas mostram as sinergias ativas, e a ficha lista "Sinergia: ..."
(a dica do texto explica o bônus). Linhas douradas mostram a aura do Estandarte.
| Par | Nome | Bônus |
|---|---|---|
| Gelo + Canhão | Gelo Quebradiço | Canhão +20% de dano |
| Gelo + Raios | Supercondutor | Raios +1 salto |
| Fogo + Vento | Fole | Fogo queima +30%; Vento +0,3 de área |
| Veneno + Fogo | Gás Inflamável | Fogo +15% de dano; Veneno +1 carga máxima |
| Arqueiros + Balista | Linha de Tiro | as duas +0,4 de alcance |
| Magos + Raios | Ressonância | as duas +12% de dano |
| Veneno + Vento | Nuvem Tóxica | Veneno +0,5 de área |

### Prioridade de alvo
Cada torre que ataca tem um botão "Alvo: ..." na ficha (ou a tecla T com a torre escolhida), que troca entre
**Primeiro** (o mais adiantado, padrão), **Último**, **Mais forte** (mais vida agora), **Mais rápido** (velocidade
atual, contando lentidão e atordoamento) e **Voadores** (voadores antes; depois o mais adiantado).

### Loja e atalhos
- A loja tem 10 torres e o Mercado; com tantas torres os botões ficam mais estreitos (o custo continua embaixo).
- Teclas: 1 a 9 e 0 escolhem as torres na ordem da loja, M o Mercado, U melhora, T troca o alvo, Delete vende.
- A dica de cada torre na loja mostra os poderes dos níveis 2 e 3, os dois caminhos do nível 4 e as sinergias.

### Equilíbrio das torres
`tests/guardiao_towers_sim.gd` joga a campanha com cada torre "sozinha" (Gelo, Vento e Estandarte jogam com
Arqueiros, que dão o dano) e mostra até onde chega e o dano por moeda gasta; `SIMBRANCH=b` no
`tests/guardiao_sim.gd` faz o robô escolher sempre o caminho B.
Resultado em 24/12 (Difícil, caminho A; "onda N" = onde perdeu):
| Torre | Vale | Passo | Dunas | dano/ouro (Passo) |
|---|---|---|---|---|
| Arqueiros | vence | vence | vence | 15,1 |
| Balista | vence | vence | vence | 13,3 |
| Fogo | vence | vence | vence | 14,7 |
| Gelo (+Arqueiros) | vence | onda 7 | onda 14 | 4,7 |
| Canhão | onda 10 | onda 6 | onda 8 | 4,8 |
| Magos | onda 15 | onda 3 | onda 5 | 5,3 |
| Raios | vence | vence | onda 13 | 15,3 |
| Veneno | vence | vence | onda 14 | 14,0 |
| Vento (+Arqueiros) | vence | vence | onda 14 | 12,0 |
| Estandarte (+Arqueiros) | vence | onda 8 | onda 15 | — |

Raios e Veneno ficam no grupo de Balista e Fogo (nenhuma passa das antigas); Vento fica perto do Gelo, e o
Estandarte é um multiplicador para quem junta torres. Canhão e Magos sozinhos sempre foram fracos (o Canhão não
acerta voadores e os Magos são caros no começo); junto com as outras continuam úteis.

## Dificuldade e recompensa
| | Fácil | Normal | Difícil |
|---|---|---|---|
| Vida dos monstros | 75% | 100% | 140% |
| Vidas da Brasa | 25 | 20 | 15 |
| Ouro inicial | +25% | normal | -10% |
| Brasas ganhas | x1 | x2 | x3 |

- **Estrelas por fase**: 3 terminando com 90% das vidas, 2 com 50%, e 1 por vencer.
- **Primeira vitória** em cada dificuldade dá a recompensa cheia. Repetir dá um terço.

## História (curta, uma tela antes de cada mapa)
O Rei Cinzento apagou as fogueiras do reino. Resta uma brasa, levada de vale em vale por quem ainda a guarda.
Cada mapa é um trecho da fuga, e o chefe de cada um é um general do rei.

## Modo infinito
- Abre depois de vencer o mapa em qualquer dificuldade.
- As ondas não acabam: a vida dos monstros cresce aos poucos e um chefe aparece a cada 10 ondas.
- O recorde de ondas fica salvo, e cada 5 ondas vencidas rendem brasas.

## Cartas, baralho e poderes
Código: `scripts/guardiao/guardiao_cards.gd` (dados, baralho, poderes, salvamento), `guardiao_magic.gd` (efeitos
em jogo, mira, desenho no mapa), `guardiao_card.gd` (arte das cartas, estende a `VersusCard` sem mudar o 1v1),
`guardiao_power_icon.gd` + `guardiao_powers_ui.gd` (barra de poderes) e `guardiao_arsenal.gd` (aba Arsenal).

### Cristais e mão
- Começa com 2 cristais e ganha 1 por onda chamada (máximo 6). A mão começa com 3 cartas e ganha 1 por onda (até 4).
- As cartas saem do **baralho escolhido** (embaralhado; quando acaba, volta embaralhado sem as cartas da mão).
- Cartas com mira: clicar na carta entra no modo de mira; clique esquerdo no mapa lança, direito ou Esc cancela.
  A mira mostra a área, os monstros que ela pega e fica vermelha onde não vale (fora da estrada, sem torre).

### Cartas (21 no total; as 6 antigas continuam iguais)
| Carta | Cristais | Raridade | Abre com | Efeito |
|---|---|---|---|---|
| Chuva de Flechas | 3 | comum | — | 20 + 6/onda em todos os monstros (fura armadura) |
| Torres em Fúria | 2 | comum | — | torres 30% mais rápidas por 8 s |
| Inverno | 2 | comum | — | monstros 35% mais lentos por 8 s |
| Pedreiros | 2 | comum | — | +2 vidas da Brasa |
| Rio Transbordante | 3 | rara | — | prende quem está a até 8 casas da Brasa por 2,5 s |
| Bênção | 3 | rara | — | torres +30% de dano por 8 s |
| Raízes | 2 | comum | — | área (2,5) por 4 s: quem passa fica preso 1,5 s; chefes só lentos |
| Sobrecarga | 1 | comum | — | numa torre: recarrega na hora e atira 2x mais rápido por 10 s |
| Saque Rápido | 1 | comum | 1 estrela | ouro 50 + 8/onda, custa 1 vida (precisa ter mais de 1) |
| Chuva de Brasas | 3 | rara | 1 | área (2,8) por 5 s: queima 15 + 4/onda por segundo, pega voadores |
| Marca do Caçador | 2 | rara | 2 | monstros da área recebem +35% de dano de tudo por 8 s |
| Meteoro | 4 | épica | 2 | cai em 0,8 s: 70 + 16/onda mágico em área (2,2), atordoa 1 s |
| Muralha | 3 | rara | 3 | barricada na estrada por 12 s (vida 150 + 30/onda); o chão para e bate nela |
| Pergaminho | 1 | comum | 4 | compra 2 cartas |
| Portal Arcano | 3 | épica | 5 | por 6 s quem entra volta 8 casas na estrada (chefes não) |
| Chamado da Guarda | 4 | épica | 6 | 3 guardiões por 15 s: barram até 2 monstros cada e lutam; o arqueiro acerta voadores |
| Eco | 2 | épica | 8 | repete a última carta, de graça e no mesmo lugar (não o Pacto) |
| Escudo da Brasa | 3 | rara | 9 | 10 s sem perder vidas (chefes tiram metade) |
| Forja Ardente | 4 | épica | 10 | 10 s com todas as torres um nível acima (até o 4) |
| Pacto de Cinzas | todos (mín. 3) | lendária | 12 | cada cristal: 15 + 5/onda em todos e +8% de dano das torres por 10 s |
| Tempestade | 5 | lendária | 16 | 6 s de raios: 45 + 9/onda num monstro ao acaso a cada 0,35 s |

- **Abre com**: estrelas somadas em todas as fases e dificuldades (só jogando; nada se compra com dinheiro).
- Combinações pensadas: Marca + Balista contra Blindados; Raízes contra Velozes; Muralha/Guarda contra enxames de
  Miúdos; Portal quando a defesa vaza no fim da estrada; Chuva de Brasas contra Regeneram e voadores.

### Baralho (aba Arsenal)
- Leva de 5 a 8 cartas, sem repetir; no máximo 3 épicas e 1 lendária.
- Clicar numa carta mostra o que ela faz e o botão de pôr/tirar; trancadas mostram as estrelas que faltam.
- Baralho padrão (e de quem já tinha salvamento): as 6 antigas + Raízes + Sobrecarga.

### Poderes ativos
Barra à esquerda na partida, teclas **Z, X, C**. A recarga aparece como pizza escura com os segundos e só corre
durante as ondas (esperar entre ondas não enche os poderes). Começam prontos.

| Poder | Mira | Abre com | Nível 1 → 3 | Recarga (s de onda) |
|---|---|---|---|---|
| Fogo da Brasa | área | — | 3 bolas de 40 → 64 (+9/onda) | 70 / 60 / 50 |
| Sopro do Inverno | área | — | congela 2,5 → 3,5 s (chefes 60% lentos) | 75 / 65 / 55 |
| Lança de Luz | área com alvo | — | 120 → 192 (+25/onda) no mais forte | 45 / 40 / 35 |
| Grito da Brasa | — | 3 estrelas | quem está a 7 casas da Brasa volta 5 → 7 casas | 80 / 70 / 60 |
| Milícia | estrada | 6 | 2 → 4 milicianos por 12 s | 70 / 60 / 50 |
| Martelo do Rei | — | 9 | torres recarregam e +50% de cadência por 5 → 7 s | 75 / 65 / 55 |

- Leva 2 poderes; o terceiro espaço abre com 12 estrelas. Cada nível custa brasas (6 e depois 14), as mesmas
  ganhas nas fases; o nível também é só progresso de jogo.
- Salvamento: `user://guardiao.json` ganhou `baralho = {deck, powers, lv}`; salvamentos antigos abrem com o padrão.

### Equilíbrio
Robô: `tests/guardiao_cartas_sim.tscn` (estende o `guardiao_sim.gd`, joga cartas e poderes). Variáveis
`BARALHO=antigas|novas|misto|lendas|tempestade`, `PODERES=fogo,inverno`, `NIVEL=1..3`, `SEMCARTAS=1`.
Teste de regras: `tests/guardiao_cartas_teste.tscn` (cada carta e poder, baralho, limites, salvamento antigo).
Fotos: `tests/guardiao_cartas_shots.tscn -- <pasta> cartas`.

Resultado (vidas que sobram na Brasa, Difícil, robô médio/bom; "antes" = só as 6 cartas antigas, sem poderes):
- Passo Gelado, bom: antes perde na onda 11 → agora vence com 9/15. Médio: 15/15 → 13/15 (ruído).
- Dunas do Rei, médio e bom: 10/15 → 10/15. O robô fraco perde no Normal das Dunas nos dois casos.
- Progresso máximo (3 poderes no nível 3, baralho de lendárias), Dunas, médio: 9/15 → 14/15.
- Conclusão: no começo as cartas novas e os 2 poderes ajudam pouco (dão escolhas, não vitória); o progresso
  completo pesa como a teia de talentos. A recarga só corre durante as ondas para não virar estoque grátis.

## MVP (o que entra agora)
- 3 mapas, 3 dificuldades, 15 ondas por mapa, chefe na última onda;
- 10 torres com 4 níveis cada (dois caminhos no nível 4, sinergias e prioridade de alvo); vender devolve 70%;
- 8 talentos permanentes; estrelas e recorde salvos em `user://guardiao.json`;
- modo infinito por mapa, velocidade x1/x2 e pausa;
- equilíbrio conferido por um robô que joga sozinho (`tools/guardiao_sim.gd`).

## Depois do MVP
- ~~Escolha entre dois caminhos no nível 4 de cada torre~~: feito (ver "Torres e mecânicas de torre").
- ~~Poder ativo da Brasa~~: feito (ver "Cartas, baralho e poderes": 6 poderes com recarga e níveis).
- ~~Mais mapas e monstros próprios do modo~~: feito (20 mapas em 5 mundos, 10 monstros, chefes com fases).
- Uma tela de história ilustrada.
