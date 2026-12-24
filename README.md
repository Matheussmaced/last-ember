# LAST EMBER

Tower defense, RPG e estratégia em pixel art isométrica, feito em Godot 4.8 (GDScript) para Windows. Funciona totalmente offline e não usa serviços pagos.

![Menu principal](docs/img/menu.png)

## O que é

Você é o explorador de uma vila que sobrou de um reino em ruínas. De dia, explora um continente gerado ao acaso, colhe recursos, constrói e cuida dos moradores. De noite, monstros saem da escuridão e atacam as vilas. A derrota não apaga o seu progresso: você perde o que estava em jogo naquela noite, não a campanha.

O nome vem da ideia central: a vila é a última brasa, e é preciso mantê-la acesa até o amanhecer.

![Vila de dia, com a rota dos monstros marcada em vermelho](docs/img/vila-rota.png)

## Como o jogo funciona

**Dia e noite.** Durante o dia você anda pelo mapa, coleta madeira, pedra, ferro, comida e ouro, constrói e treina. Ao anoitecer a noite vem em duas a quatro levas, com um respiro entre elas. Antes de tocar o sino você pode ver quais monstros virão, de qual direção, e mostrar a rota no mapa.

![Janela da próxima noite](docs/img/proxima-noite.png)

**O explorador.** O personagem principal é um andarilho com mochila, com 18 aparências para escolher (lenços, chapéus, capuzes e mantos), e não luta. Ele corre o mapa, recolhe o que os monstros deixam, conversa com moradores, pesca, descansa, arma barraca e chama os heróis quando vê um inimigo.

![Criação do personagem](docs/img/personagem.png)

**Moradores e vilas.** A partida começa com 2 moradores. Cada casa abriga 1 morador no nível 1 e ganha uma vaga por nível, até 4. Na casa você chama um novo morador, que chega andando de fora da vila depois de um tempo. Os moradores trabalham sozinhos ou obedecem às suas ordens (coletar, construir, lavrar, lutar). A vila cresce de acampamento a capital, e você pode fundar novas vilas em outros pontos do continente.

**Prefeito.** O explorador também é o prefeito: o título sobe com a vila, ele discursa na praça uma vez por dia e escolhe decretos (impostos, mutirão, festa, guarda noturna e outros), cada um com uma vantagem e um custo.

**Mundo.** A semente decide onde a vila nasce: vale verde, gelo, deserto, selva ou pântano, cada um favorecendo e prejudicando recursos diferentes.

**Heróis.** Heróis são chamados ao Quartel e chegam andando de fora da vila, com classe, nível, pontos de atributo e oito encaixes de equipamento (elmo, ombreiras, peitoral, luvas, arma, botas, anel e amuleto), cada peça com sprite e raridade. Uma barra à direita permite selecionar um ou vários heróis rapidamente e mandá-los atacar.

**Torres e defesa.** São seis torres (arqueiros, balista, gelo, fogo, magos e canhão), além de muralhas e portões. Torres, muralhas e portões podem ser colocados em qualquer lugar já explorado. Cada torre tem 10 níveis, e cada nível muda o desenho, com uma janela que mostra o que melhorou.

![Menu de construções](docs/img/construcoes.png)

**Montarias.** Burro, cavalo e cavalo de guerra, em três categorias, renderizados em 3D e convertidos para pixel art em 8 direções. O explorador anda sentado na sela.

![Montarias](docs/img/montarias.png)

**Mundos novos.** Cada partida gera um mundo diferente. Para repetir um mundo, digite a mesma semente ao criar o personagem.

![Noite em Brasaforte](docs/img/noite.png)

## Como rodar

### Opção 1: jogar o executável (sem instalar nada)

1. Baixe `LastEmber.exe` na página de Releases do repositório.
2. Dê dois cliques no arquivo. Não é preciso instalar o Godot.

Requisitos: Windows 10 ou 11 de 64 bits e uma placa de vídeo com suporte a OpenGL.

O executável não é assinado, então o Windows pode mostrar o aviso "O Windows protegeu o computador". Clique em Mais informações e depois em Executar assim mesmo.

O progresso é salvo no próprio computador, em `%APPDATA%\Godot\app_userdata\Vigilia de Brasaforte\save.json`. A pasta mantém o nome antigo de propósito, para quem jogou antes de o jogo se chamar LAST EMBER não perder o progresso.

### Versão demo

`LastEmberDemo.exe` é uma amostra gratuita do jogo, com o mesmo conteúdo e alguns limites:

- um só personagem jogável: o explorador com a aparência "Lenço azul". O guerreiro inicial defende a vila, mas não dá para recrutar outros heróis;
- 7 noites; depois da sétima dá para continuar construindo de dia, mas a próxima noite não começa;
- Centro da Vila até o nível 2 e as outras construções até o nível 3;
- só o burro no estábulo.

A demo guarda o progresso em `demo_save.json`, separado do jogo completo.

### Opção 2: abrir o projeto no Godot

1. Baixe o Godot 4.8 em godotengine.org (versão padrão, não precisa da versão .NET).
2. No gerenciador de projetos, escolha Importar e selecione o arquivo `project.godot`.
3. Aperte F5 para jogar.

Prefira uma pasta de caminho curto, por causa do limite de 260 caracteres do Windows.

## Controles

| Comando | Ação |
|---|---|
| Clique / arrastar caixa | selecionar moradores, tropas ou construção |
| Botão direito | dar ordem: andar, coletar, construir, lavrar, atacar |
| WASD / mouse | andar com o explorador / direção do olhar |
| R / Q | chamar um herói contra o inimigo (sob o mouse ou o mais próximo) / poção |
| K | heróis: chamar ao Quartel, evoluir e equipar |
| Tab / Shift+Tab | selecionar todos os heróis / mandá-los atacar (a barra de retratos fica à direita) |
| P | mostrar por onde os monstros vêm esta noite |
| J / Y | comprar montaria / montar e desmontar |
| E | conversar, pescar (E de novo quando a boia afundar), descansar, investigar local |
| X / G | sentar / armar ou desmontar a barraca |
| Setas, botão do meio, bordas da tela | mover a câmera |
| Roda do mouse / Espaço | zoom / voltar ao herói |
| Z | próximo morador parado |
| L | pausar e continuar (a câmera segue livre) |
| + | velocidade do jogo: x1, x2, x3 |
| Ctrl+1 a 9 / 1 a 9 | criar grupo / selecionar grupo |
| B V M I C T F H | construir, vilas, mapa, mochila, herói, talentos, forja, ajuda |
| N | ver a próxima onda e anoitecer |
| F11 / Esc | tela cheia / fechar janela ou pausar |

O volume da música e dos efeitos fica em Configurações. Dentro do jogo, o botão Como jogar e a tecla H abrem a ajuda completa.

## Para quem quer mexer no código

- `scripts/` tem o código do jogo, separado em núcleo, mundo, unidades, interface e progressão. Os dados (construções, monstros, ondas) ficam em `data/`.
- `docs/ARQUITETURA.md` explica a estrutura e `docs/FUNCIONALIDADES.md` lista o que está pronto e o que falta, versão por versão.
- `tools/` tem os geradores de arte (inclusive o renderizador 3D para pixel art das torres e montarias) e o script de exportação.
- `folhas/` tem todos os sprites do jogo juntos em folhas separadas por categoria (explorador, moradores, heróis, monstros, chefes, montarias, torres, construções, natureza, objetos, equipamentos, itens, interface e terreno). `folhas/INDICE.md` diz o que é cada linha de cada folha. Para gerar de novo depois de mudar a arte: `godot --headless --path . --script res://tools/export_sheets.gd`.


## Exportar e testar

Exportar para Windows:

    godot --headless --path . --export-release Windows build/LastEmber.exe

Exportar a demo (preset "Windows Demo", com o recurso `demo`):

    godot --headless --path . --export-release "Windows Demo" build_demo/LastEmberDemo.exe

Testes:

    godot --headless --path . res://tests/test_runner.tscn
    godot --headless --path . res://tests/test_runner.tscn -- night      (só uma suíte)
    sh tools/test_export.sh <godot_console.exe> C:/pasta/temporaria      (dentro do executável)
    godot --path . --resolution 1280x720 res://tests/shots.tscn -- C:\pasta\existente vila   (capturas)

`tools/smoke.ps1` também **regenera** ícones, interface, chão e `data/`, sobrescrevendo edições manuais.

Documentação: [arquitetura](docs/ARQUITETURA.md) e [funcionalidades](docs/FUNCIONALIDADES.md).
