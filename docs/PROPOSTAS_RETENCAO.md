# Como prender o jogador: análise e propostas

Resumo de dois subagentes (loops de engajamento e conteúdo novo). Nada foi implementado. Complementa a lista de `AUDITORIA_0.7.1.md` sem repeti-la.

## Onde o jogador perde o interesse hoje (conferido no código)

| Momento | Por quê |
|---|---|
| Noite 5 (~40 min) | As 13 tarefas guiadas acabam e nenhum objetivo novo aparece. |
| Noite 16 (~2h10) | O demônio é o último monstro comum novo; depois disso só os números sobem. |
| Noites 21 a 24 | Não entra chefe novo; os 6 do "mundo vivo" só vêm na 25. |
| Onda 15 a 50 | Nenhum marco de onda por ~7 horas. |
| ~3 h | O corcel é a última montaria. |
| Noite 30+ | 25% dos drops já são lendários e cada peça tem 1 atributo só: o loot perde valor. |
| Qualquer partida nova | O modificador de cada noite é fixo pela semente da onda, então quem rejoga já sabe o que vem. |
| Derrota | Perde 30% do estoque sem nenhuma ajuda: é onde a pessoa mais larga o jogo. |

## As 10 mudanças de maior impacto (sem arte nova nas 7 primeiras)

1. **Gancho ao amanhecer:** a tela da noite termina com 3 linhas sobre a próxima ("Amanhã: Lua de Sangue", "Falta 1 noite para o Lich"), mais contador de chefe e barra da meta mais próxima no HUD.
2. **Derrota em degraus:** 15%, 10% e depois 5% de perda; a partir da 2ª derrota seguida, Bênção do Templo opcional (-15% de vida inimiga, metade da recompensa). Limite de 6 min por noite.
3. **Loot com valor:** Comum 62%, Raro 28%, Épico 8,5%, Lendário 1,5%; garantia de Épico a cada 25 peças; afixos (Raro 2, Épico 3, Lendário 3 + efeito único).
4. **Elites "Marcado pela Brasa":** 1 em 60 monstros a partir da noite 3, contorno dourado, +250% de vida, 5x moedas e peça Rara garantida.
5. **Noites surpresa sorteadas na hora:** Noite Calma (8%), Chuva de Brasas (5%), Eclipse (3%, da noite 20 em diante), Lua Vermelha (toda a horda por um lado só, dobro de loot).
6. **Tarefas em capítulos II a IV** (+30 tarefas até a noite 30) e marcos a cada 5 noites até a 100.
7. **Feitos de herói e torres veteranas:** epítetos por estatística ("Lia, Flagelo dos Mortos") e torres com nome depois de 500 abates.
8. **Mascate errante** (25% dos dias, peça épica à venda) e **monstro Errante nomeado** que foge e volta mais forte.
9. **Eclipse nas noites 21 a 24** com variantes recoloridas dos monstros, para tapar o buraco antes da 25.
10. **Bestiário em estrelas** (50/250/1000 abates), relíquias de chefe e Crônica da Vila (álbum de 40 páginas).

## Novidades para o mundo surpreender

- **Enredo "A Última Brasa":** a fogueira do Centro é a última chama do reino. Acender 6 santuários (um por bioma) e levar a brasa ao Farol Antigo na noite 50. Três finais conforme as escolhas.
- **Eventos:** Eclipse de Brasa ao meio-dia, Caravana Errante, Estrela Cadente com Ferro Celeste, Febre do Pântano, Feira da Colheita depois de chefe, Migração de Bestas, Tempestade de Cinzas, Desertores (escolha moral).
- **Exploração:** Eremita com cadeia de 4 pedidos, 6 peixes lendários com horário, criptas com puzzle de placas, mapas rasgados que levam a tesouro, Mercador Sombrio de itens amaldiçoados, ecos dos caídos (lore).
- **Vila:** personagens com história (ferreira cega, órfão que vira herói, frei em crise, velha das lendas), traços dos moradores, casais que geram moradores.
- **Montarias e mascotes:** Alce de Cristal, Lagarto de Cinza, Corvo Mensageiro, Cão de Caça, Gato da Taverna.
- **Classes novas:** Lanceiro, Alquimista, Domadora, Vigia Cinzento.
- **Economia:** armas nomeadas com Ferro Celeste, cozinha da taverna, rotas comerciais entre vilas, relíquias de guardião que mudam regras.
- **Depois da onda 50:** Noite Sem Fim com modificadores acumulados, Expedição ao Abismo (masmorra em andares), terras de cinza habitáveis, estátuas de heróis lendários, chefes em versão pesadelo.

## Ordem sugerida

- **0.8:** itens 1 a 6 acima, mais Lua Vermelha, traços dos moradores e mapas rasgados. Quase tudo sem arte nova.
- **0.9:** enredo e santuários, mascate e Errante, bestiário, peixes lendários, Brasas da Memória (meta-progressão da auditoria).
- **1.0:** final do enredo, masmorra, classes e monstros novos (dependem de folhas de arte).
