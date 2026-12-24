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
- **Monstros com contra-jogo**:
  - armadura pede Balista ou Magos;
  - voadores ignoram a rota e voam direto à Brasa, e o Canhão não os acerta;
  - slimes se dividem;
  - os chefes têm muita vida.
- **Talentos permanentes** (8 talentos, 3 níveis cada) pagos com as brasas ganhas nas fases.
- **Mapas únicos**: rota, terreno, entradas e obstáculos próprios.
  - **Vale das Cinzas**: uma rota em S.
  - **Passo Gelado**: duas entradas que se juntam.
  - **Dunas do Rei**: uma espiral longa em volta da Brasa, com muitos voadores.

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

## MVP (o que entra agora)
- 3 mapas, 3 dificuldades, 15 ondas por mapa, chefe na última onda;
- 6 torres com 4 níveis cada; vender devolve 70%;
- 8 talentos permanentes; estrelas e recorde salvos em `user://guardiao.json`;
- modo infinito por mapa, velocidade x1/x2 e pausa;
- equilíbrio conferido por um robô que joga sozinho (`tools/guardiao_sim.gd`).

## Depois do MVP
- Escolha entre dois caminhos no nível 4 de cada torre.
- Poder ativo da Brasa (chuva de brasas com recarga).
- Mais mapas, monstros próprios do modo e uma tela de história ilustrada.
