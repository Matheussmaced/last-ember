# Auditoria da 0.7.1 (bugs e gráficos)

> Itens 1, 2, 3 e 5 corrigidos na 0.7.2. O item 4 foi mantido de propósito: sem o guerreiro inicial a demo perde a primeira noite.

Feita por dois subagentes (código e imagens). Os itens marcados como conferidos foram confirmados no código e nas capturas. Evidências em `capturas/auditoria/` (fora do Git).

## Bugs e defeitos confirmados

| # | Gravidade | O que acontece | Onde | Correção sugerida |
|---|---|---|---|---|
| 1 | Alta | Demo: depois da noite 7, os moradores entram no abrigo ao entardecer e nunca mais saem. | `world.gd` `start_night` (ramo da demo) e o entardecer | Soltar o abrigo (`release_all`) e zerar `dusk_called` no ramo da demo. |
| 2 | Alta | Corpo antigo aparece borrado por cima da folha nova por 0,1 s ao virar, ao trocar trabalhar/andar e ao trocar de ofício. É o "erro de sprite na animação". | `unit.gd` `_leave_ghost` | Não deixar rastro quando a folha nova está visível. |
| 3 | Média | Chefes pulam para o lado ao virar para a esquerda (até 88 px no golpe do lich e da rainha aranha); o corpo sai de cima da sombra. | `enemy.gd` `_sheet_frame` com `flip_h` | Espelhar o deslocamento: `offset.x = -(w - x)` quando virado. |
| 4 | Média | Demo: começa com um herói guerreiro, embora a demo prometa só o explorador. | `world.gd` `_first_champion` (2 chamadas) | Não dar o herói inicial na demo, ou mudar o texto da demo. |
| 5 | Média | A barra de vida dos monstros com folhas novas fica no meio do corpo, escondida atrás dele. | `enemy.gd` `_draw` | Calcular a altura pela folha nova e desenhar a barra acima do sprite. |
| 6 | Baixa | Rainha Aranha: golpe com o abdômen cortado reto na borda da folha. | `assets/anim/units/spider_queen_attack.png` | Reexportar com margem. |
| 7 | Baixa | Morador andando para cima volta ao desenho antigo (o pacote não tem costas). | `unit.gd` (`plain` exige `not up`) | Precisa de folhas de costas, ou fica como limitação. |
| 8 | Baixa | Costas do explorador nas aparências com capa ou túnica: silhueta e cor diferentes da frente. | `ExplorerArt` (quadro de costas) | Igualar máscara e paleta da capa. |
| 9 | Baixa | Heróis não têm animação de golpe (ficam parados ao bater). | `unit.gd` `dress_hero` usa a folha do explorador sem arma | Dar arma por classe ao herói. |

## Suspeitas (não confirmadas)
- O cursor de espada pode ficar preso ao abrir janelas ou voltar ao menu.
- A noite não tem limite de tempo: um monstro preso pode impedir o amanhecer.
- A desistência do inimigo à distância compara a vida de alvos diferentes se ele trocar de alvo.
- Um projétil pode perseguir um monstro novo reaproveitado do mesmo pool.
- A luz da torre fica fora de sincronia durante o disparo.
- Torres balista 2-3 e canhão 2-3 sem janelas acesas à noite.
- O pior quadro do teste de carga chega a 123 ms (média 11 ms).

Fica fora: a pose de sentar não existe porque foi retirada a pedido.

# Propostas de novidades

Resumo do subagente de design. Nada foi implementado.

**Diagnóstico:** a partida não tem fim nem motivo para recomeçar; as noites mudam pouco; as torres sobem do 1 ao 10 sem escolha; os objetivos acabam cedo; o equipamento é raso.

**0.8 "Escolhas"** (quase sem arte nova)
1. Presságios da noite: cada noite tem um tema (só voadores, cerco, mortos que voltam) anunciado ao entardecer.
2. Especialização das torres no nível 5, com 2 ramos por torre (ex. Arqueiros: Rajada ou Atirador; Canhão: Morteiro ou Metralha; Balista: Perfurante ou Caça-chefes).
3. Bestiário (páginas destravadas por abates, +5% de dano contra o tipo) e 40 a 60 conquistas locais.
4. Contratos da Taverna: 3 objetivos diários com recompensa.

**0.9 "Raízes"**
5. Brasas da Memória: encerrar a partida rende brasas para um Altar permanente (estoque inicial, herói extra, novos biomas iniciais). Desafio diário offline pela semente da data.
6. Quatro monstros novos com função contra estratégias atuais: Escaravelho de Areia (passa por baixo de muros), Carniçal Portador (solta larvas ao morrer), Mariposa Cinzenta (silencia torres de fogo e magia), Lobo de Gelo Alfa (acelera a matilha). Monstros do bioma da vila aparecem 2x mais.

**1.0 "Brasa Eterna"**
7. Estações e clima; torres Sino de Vigília (suporte) e Relicário (raio em cadeia contra mortos-vivos).
8. Ascensão de heróis (nível 30), conjuntos de equipamento, chefe Arauto Sem Rosto (rouba torres), covis por bioma.

Outras ideias: incursão noturna do explorador para apagar portais, afinidade entre heróis, juramentos opcionais (+25% de brasas), Xamã Ossudo, Ogro Carregador, Sanguessuga do Brejo, torres Atoleiro Alquímico, Arpão de Correntes e Forte de Guarnição.

Custo de arte estimado: cada monstro novo leva 3 a 4 dias de folhas; cada torre, 1,5 a 2 semanas (10 níveis).
