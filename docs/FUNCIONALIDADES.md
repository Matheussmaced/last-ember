# Funcionalidades

## Implementadas
- Continente de 256x256 com 9 regiões, rios, pontes, mar em toda a volta e névoa de guerra
- 27 locais com tesouro e guardiões
- Moradores com ordens: coletar, construir, lavrar, andar; chegam sozinhos conforme há casas e comida
- Várias vilas, cada uma com seu Centro, moradores e defesa
- Dia e noite: moradores se abrigam ao anoitecer e voltam ao trabalho ao amanhecer
- Criação do herói: 6 classes, nome, cores de roupa, cabelo e pele (onde visíveis); uma habilidade por classe
- 16 construções (inclui Taverna e Mercado), níveis 1-10 em três aparências, reparo e demolição
- Quartel com guerreiro, arqueiro, mago e sacerdote
- 18 monstros, 4 deles chefes que se alternam a cada 5 ondas
- Ondas sem fim em várias frentes, divididas entre as vilas; derrota sem perda da progressão
- Nível, 5 atributos, 21 talentos, mochila, forja básica e marcos
- Corpo articulado: passada ligada à distância andada, respiração, golpe de ferramenta em sincronia com som e poeira
- Herói olha para o mouse e prefere o inimigo na mira
- Pescar, sentar, acampar (bônus Descansado) e conversar com os moradores
- Moradores com nome, que passeiam, conversam, sentam e acenam quando estão sem trabalho
- Progresso da vila: 7 estágios com metas, recompensa, bônus e enfeites; felicidade que afeta coleta e crescimento; pedidos dos moradores
- Música (menu, dia, noite, chefe), ambiente por região e efeitos, todos sintetizados para o jogo
- Interface e fonte pixel próprias, salvamento com conversão da versão anterior

## Pendentes
- Equipamentos e sua fabricação
- Estações e clima
- Oficina, Torre de observação e Laboratório
- Multiplayer P2P 1v1
- Cavernas e interiores; mapas diferentes a cada partida
- Gamepad, troca de teclas e tradução

## Limitações conhecidas
- O áudio foi medido (volume, emendas, afinação), mas não avaliado de ouvido.
- Monstros só têm desenho de frente. As costas de guerreira, mago e minerador foram adaptadas de quadros de frente.
- O balanceamento foi verificado só por simulação, não por pessoas jogando.
- Os sprites de pessoas e monstros vêm das folhas enviadas: confirme os direitos de uso antes de publicar.

## 0.4.0
Feito: explorador que não luta, moedas e equipamentos no chão, heróis recrutáveis com evolução, três torres novas
(balista, gelo, fogo), janela e música de melhoria, noites em levas, três montarias, mundo por semente, árvores e
minérios que renascem, costas e passos redesenhados.

Limites conhecidos: as costas da guerreira e do mago são repintadas por código (as folhas de arte não trazem essas
vistas) e têm menos detalhe que a frente; a montaria tem só perfil (esquerda e direita); o equilíbrio das levas e dos
preços foi verificado por testes automáticos, não por partidas longas de um jogador.

## 0.5.0
Feito: montaria redesenhada (modelo 3D, 8 direções, trote), personagem principal como boneco personalizável sem classe,
pernas com joelho desenhadas quadro a quadro para todos os personagens, rota dos monstros no chão e no minimapa,
defesas em qualquer lugar explorado, 10 desenhos por torre (um por nível) e barra de seleção de heróis.

Limites: o boneco do explorador e as pernas são desenhados por código, mais simples que as folhas de arte dos heróis;
as pernas de monstros continuam no sistema antigo; a rota mostra o ponto central de cada lado (os monstros nascem
perto dele, com pequena variação); sem teste de longa duração para o equilíbrio das levas.
