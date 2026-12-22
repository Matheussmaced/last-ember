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

## 0.6.4

- Hordas em bandos: os monstros não chegam mais um a um. Cada bando surge junto, do mesmo lado, com 6 inimigos na primeira noite (até 14 nas mais avançadas), e o próximo vem 3,5 s depois.
- Mais monstros por noite: a primeira noite tem cerca de 50 (antes 25). Em simulação, a vila inicial sem nenhuma melhoria termina a primeira noite com só um terço da integridade; a segunda pede ao menos uma torre a mais; a terceira, duas torres e uma melhoria.
- O crescimento nas noites avançadas ficou parecido com o anterior, para o fim do jogo não virar parede.

## 0.6.3

- HUD mais claro. O menu da esquerda agora tem nome em cada botão (Construir, Vilas, Heróis, Mochila, Explorador, Talentos, Montaria, Mapa, Menu), com a tecla de atalho ao lado, no estilo escuro com bronze que acende ao passar o mouse.
- Ícones redesenhados em 16x16: martelo de construção (antes parecia uma foice), casa, mapa, mochila, explorador, elmo dos heróis, cavalo, estrela, engrenagem, sino, sol, lua e outros.
- Relógio com hora do dia (06:00 a 18:00), pausa (L) e velocidade x1, x2 e x3 (+). Com o jogo pausado a câmera continua livre.
- Painel de Tarefa: uma sequência de 13 metas que ensina o jogo (coletar, chamar morador, construir torre, sobreviver à noite, quartel, herói, prefeitura, explorar...). Cada uma mostra como fazer, o progresso, um botão "Mostrar" que leva ao lugar certo e paga um pouco de ouro. Em saves antigos, o que já foi feito é pulado sem recompensa.
- Cartão de Dica no canto inferior esquerdo: muda sozinho, dá dicas do momento (moradores parados, vagas cheias) e some com o X. Pode ser desligado em Configurações > Mostrar dicas e ajuda.
- Tamanho do HUD em Configurações: Pequeno, Menor, Normal ou Grande. Fica salvo entre partidas e não mexe no zoom do mapa. Se faltar espaço, o painel de Tarefa fica compacto (só o título e o progresso) para não cobrir o minimapa.

## 0.6.2

- Recursos maiores: árvore 110 (antes 60), pedra 160 (100), ferro 120 (80), ouro 100 (70), frutas 130 (80). Cada estágio da vila aumenta mais 8% no que cada nó rende.
- Rebrota natural: a cada 40 s de dia, e mais forte ao amanhecer, florestas, arbustos, pedras e minérios em volta de cada vila se espalham para casas livres ao lado. Árvores se espalham mais rápido que minério. Nada brota no centro da vila (raio 9), grudado em construções ou em caminhos, e a área para de receber brotos quando fica cheia (em testes, mesmo depois de muitos dias, só ~18% do entorno fica ocupado).

## 0.6.1

- Painel de construção: o X agora só fecha o painel. Demolir virou um botão próprio que pede confirmação ("Confirmar?"). Demolir uma casa ou um quartel com chamados na fila devolve o que foi pago.
- Melhorias levam tempo: ao pagar, uma barra de progresso enche (20 s + 12 s por nível; o Centro demora 60% mais) e o nível só sobe no fim. Enquanto isso o prédio continua funcionando no nível atual. A barra é salva com o jogo.
- Equilíbrio: torres crescem 24% de dano por nível (antes 32%) e as torres de arqueiro, canhão, balista e mago começam um pouco mais fracas. Heróis crescem 6% por nível (antes 8%), Força dá +8% e Vigor +10% por ponto. O XP do explorador e dos heróis pede bem mais por nível. Sem construir nada, a vila inicial já não segura a terceira noite.
- Equipamentos com oito encaixes: elmo, ombreiras, peitoral, luvas, arma, botas, anel e amuleto. Cada tipo tem um sprite próprio (espada, machado, arco, cajado e as peças de armadura), com cores por raridade: ferro, aço azul, violeta e ouro. Peças de saves antigos são convertidas (armadura vira peitoral, amuleto continua amuleto).
- Tela de equipamentos por herói (K): o herói no meio e os encaixes em volta; clicar numa peça usada guarda no baú. O baú é uma grade de sprites; clicar numa peça mostra raridade, bônus e o que o herói usa hoje, com Equipar e Vender. As moedas e peças largadas no chão usam os mesmos sprites.
- Prefeitura: os botões Decretar ficam alinhados no pé de cada cartão.

## 0.6.0

- Começo mais difícil: 2 moradores, 1 herói (guerreiro), Centro, uma casa e uma torre. Heróis com cerca de 30% menos vida e dano.
- Noites mais duras desde a primeira: inimigos chegam por duas frentes, com mais vida e dano. Sem defender, a vila termina a primeira noite com uns 73% de integridade.
- Moradores não brotam mais sozinhos. Casa nível 1 abriga 1, cada nível abre mais uma vaga, até 4 (o Centro abriga 2, a taverna 1). Na casa, "Chamar morador" (15 de comida): depois de um tempo o morador chega andando de fora da vila até a porta. Ninguém viaja à noite: o chamado espera o dia.
- Heróis são chamados ao Quartel (painel de heróis): exigem um Quartel, levam 35 s e chegam andando de fora; não gastam morador nem vaga. Tropas treinadas no Quartel também chegam andando.
- Estágios da vila pedem menos habitantes (4, 7, 11, 16, 23, 32), já que cada morador agora é chamado.
- O vale inicial muda com a semente: Vale verde, Gelo, Deserto, Selva ou Pântano, cada um com bônus e falta na coleta (ex.: deserto com pouca madeira e muito ouro). Na selva as florestas ganham palmeiras e copas largas. A mensagem de início diz onde a vila nasceu.
- Prefeitura (aba no painel das vilas): o explorador é o prefeito, com título que sobe com o estágio (de Líder do acampamento a Lorde do reino). Discurso na praça uma vez por dia (felicidade e moradores mais dispostos) e decretos com vantagem e custo: Impostos, Mutirão, Portas abertas, Festa na praça, Guarda noturna e Guildas de ofício. 1 decreto no começo, 2 na Vila e 3 na Cidade.

## 0.5.2

- Animação mais suave: ao trocar de desenho (frente, costas, lado ou roupa de ofício) o anterior fica atrás e some em 0,1 s; a direção só vira de novo depois de 0,18 s (fim do pisca-pisca em caminhos em zigue-zague); a inclinação do trabalho acompanha o golpe aos poucos.
- Coleta do explorador: em todas as 18 aparências só a ferramenta gira; o desenho (manto, capuz, cabelo) fica inteiro.
- Sem animação de sentar: descansar (X) ainda cura, mas o explorador fica de pé; os moradores não sentam mais.
- Torres e construções redesenhadas em grade nítida (metade do tamanho, paleta limitada, cada pixel dobrado) em vez da redução borrada; objetos pequenos com paleta limpa.
- Costas do explorador refeitas a partir dos desenhos do autor: cabelo com mochila e rolo (art_src/explorador_costas.png), capuz e manto no estilo do exemplo (art_src/explorador_capuz.png) e chapéu desenhado de trás, nas 18 aparências.
- Trabalhadores novos (art_src/trabalhadores2.webp): lenhador, minerador e construtor com ferramenta na mão ao trabalhar; moradores comuns em quatro roupas (fazendeiro, padrão, aventureiro, caçador), sorteadas para cada um. Ferramentas: tools/extract_workers.gd.
- Cenário novo (art_src/cenario.webp, tools/extract_scenery.gd): carvalhos, pinheiros, arbusto, planta, flor, pedras, pilar, ruínas, esqueleto, barril, caixa, baú, fardo, fogueira, placa, poste, bandeira, barricada, cerca, carroça, barraca, totem e estátua; a vila ganha fardo, caixa, bandeira, carroça e estátua ao crescer.
- Torres arqueira, mágica, canhão, flechas, gelo e fogo com o desenho da folha, crescendo nos 10 níveis e com contorno dourado do 7 ao 10. Quartel, oficina (ferreiro), mercado e castelo (prefeitura) também da folha.
- Pendente: essas construções novas ainda não têm versão noturna com janelas acesas; muralha, portão, torre do rei, terreno, ponte e água da folha ainda não foram usados.

## 0.5.1
- O explorador foi redesenhado a partir da folha enviada pelo autor (art_src/explorador.webp): 18 aparências recortadas por tools/extract_explorer.gd, com costas geradas (rosto coberto pelo cabelo ou capuz, mochila no meio das costas). A criação do personagem escolhe a aparência por miniaturas.
- Pernas: as pernas desenhadas por código foram removidas. Cada personagem usa as pernas do próprio desenho; no passo cada perna se move inteira (sobe e cruza para o meio do corpo), sem apagar linhas nem abrir fresta entre as pernas. Agachar desce o quadril; montado, as pernas abrem para os lados ou dobram de perfil.
- Pendente: a folha não tem desenho de costas nem animação quadro a quadro utilizável (as cores mudam entre quadros), por isso o movimento continua vindo do corpo articulado.
