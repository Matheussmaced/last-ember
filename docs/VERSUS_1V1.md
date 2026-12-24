# Versus 1v1 (protótipo, v0.9.1)

## Como conectar (pela internet, sem VPN e sem abrir porta)
1. Os dois abrem `LastEmber.exe` e clicam em **Versus 1v1 (rede)**.
2. Quem hospeda clica em **Criar sala**. Aparece um código de 4 números.
3. Ele passa o código para o amigo (WhatsApp etc.). O amigo digita o código e clica em **Entrar na sala**.

A conexão passa pela ponte gratuita `last-ember-ponte.onrender.com` (código em github.com/Matheussmaced/last-ember-ponte, painel no Render).
Ninguém vê o IP de ninguém. Depois de 15 minutos sem uso o servidor dorme; a primeira sala depois disso pode levar até 1 minuto para ser criada.

## Regras (0.9.1)
- São **10 rodadas**. Nas 5 primeiras, quem criou a sala **defende** e quem entrou **ataca**. Nas 5 últimas os papéis trocam, e cada um defende uma vila nova.
- **Quem defende** não depende de trabalhadores:
  - torres, muros e portões ficam prontos na hora e de graça;
  - o limite é por dia: **2 torres** (3 no primeiro dia), **12 muros/portões** e **2 melhorias**;
  - o dia dura 75 s e pode ser encerrado antes pelo botão do relógio;
  - ao amanhecer, tudo é consertado.
- **Quem ataca** não usa ouro. Cada rodada dá **pontos de horda**, que não acumulam: 15, 19, 24, 29 e 34. Cada monstro tem um custo e um limite por tipo:

  | Grupo | Custo | Limite por tipo | Libera na rodada |
  |---|---|---|---|
  | Fracos (goblin, slime, lobo, morcego, esqueleto, zumbi) | 1 | 12 | 1 |
  | Médios (arqueiro sombrio, aranha, orc, bárbaro) | 3 | 4 | 2 |
  | Fortes (mago sombrio, tropa espectral, golem, demônio) | 6 | 2 | 4 |
  | Chefe (cavaleiro negro, golem ancião, lich) | 12 | 1 | 5 |

  - Exemplo na rodada 2 (19 pontos): 10 esqueletos + 3 aranhas, ou 7 esqueletos + 4 aranhas.
  - Clique no chão entre os dois anéis para colocar o monstro escolhido (x1 ou x5 por clique). O botão direito tira e devolve os pontos.
  - **A vila do rival fica na névoa:** de dia só aparece o Centro; de noite, só o que os seus monstros estão vendo.
- A noite termina quando o último monstro cai, quando o Centro é destruído ou depois de 150 s.

## Pontos por rodada
- **Defesa:** a parte da vila que ficou de pé × 1000. Vale **0** se o Centro cair.
- **Ataque:** a parte da vila destruída naquela noite × 1000, mais **300** se derrubar o Centro.
- Vence quem somar mais pontos nas 10 rodadas.

## Limites do protótipo
- Quem ataca só posiciona monstros; não controla nada durante a noite.
- Na tela de quem ataca, árvores cortadas por quem defende não somem.
- Se alguém sair, a partida acaba para os dois.
- Ninguém pausa no 1v1: as janelas abrem com o jogo correndo.

## Teste automático (desenvolvimento)
Dá para rodar dois jogos na mesma máquina, um como anfitrião e outro como convidado:

```
LastEmber.exe -- --vs-host --vs-fast --vs-rounds=2 --vs-bot
LastEmber.exe -- --vs-join=127.0.0.1 --vs-fast --vs-rounds=2 --vs-bot
LastEmber.exe -- --vs-host-online --vs-codefile=C:/tmp/codigo.txt --vs-bot
LastEmber.exe -- --vs-join-online --vs-codefile=C:/tmp/codigo.txt --vs-bot
```

- `--vs-fast`: dia de 8 s.
- `--vs-bot`: quem ataca compra monstros sozinho.
