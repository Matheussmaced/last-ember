# Arquitetura

```
scripts/core         Events (sinais), Db (dados e texturas), Game (estado persistente), SaveManager, main
scripts/data         classes Resource: construção, inimigo, unidade, item, talento
scripts/progression  ResourceStock, Inventory, PlayerStats, TalentTree
scripts/world        World (ciclo e ordens), MapGenerator, VillageManager, BuildingManager,
                     ExplorationManager, FlowField, SceneryStreamer, Iso, shaders de chão e névoa
scripts/units        Unit (morador, tropa ou herói), UnitManager, HeroClass, shader de cores
scripts/combat       EnemyManager, WaveManager, CombatManager, Effects
scripts/ui           UIManager, Hud, Panels, Minimap, UITheme, PixelFont
data/*.tres          balanceamento (editável no inspetor)
art_src/             folhas de referência (fora do executável)
tools/               geradores de arte e dados
tests/               testes de integração e capturas
```

## Princípios
- **Estado x cena:** `Game` guarda o que persiste; `World` é recriado a cada carga.
- **Simulação em coordenadas de grade;** `Iso` converte para a tela. `World.step()` avança o jogo sem
  teclado, o que permite testar noites inteiras.
- **Caminhos:** unidades do jogador usam A*; invasores usam um campo de fluxo de 88x88 por vila,
  calculado em outra thread. Construções custam conforme a vida: o inimigo contorna ou derruba.
- **Mapa 256x256:** chão e névoa são dois quadros com shader; o cenário é criado só perto da câmera.
- **Desempenho:** pool de inimigos e projéteis e hash espacial para alcance.
- **Salvamento:** JSON com `version`, arquivo temporário, cópia `.bak` e conversão em `SaveManager._migrate`.

## Arte
- **Pessoas e monstros:** recortados das folhas 9 e 10 por `tools/extract_sprites.gd`, com máscaras para
  trocar a cor de roupa, cabelo e pele.
- **Construções e natureza:** modelos 3D originais em `tools/scenery_models.gd`, renderizados como pixel
  art por `tools/render_scenery.tscn` (precisa de janela) e unidos por `tools/merge_scenery.gd`.
- **Interface, fonte, chão e ícones:** gerados por código.

## Como expandir
- Construção, inimigo ou unidade: entrada em `tools/generate_data.gd` (ou um `.tres`) e o sprite.
- Região: entrada em `MapGenerator.REGIONS`.
- Multiplayer (não implementado): antes é preciso tornar a simulação reprodutível ou autoritativa no
  anfitrião; hoje ela usa sorteios sem semente e lê um único `Game` global.

## Riscos técnicos
- Testes de carga mostraram quadros isolados acima de 100 ms; a média fica bem abaixo do limite.
- O mapa é fixo: todas as partidas usam o mesmo continente.

## Animação, atividades e progresso
- **Corpo articulado:** `Unit.FRAMES` escolhe um desenho estável por direção; `units/body.gdshader` separa pernas,
  tronco e cabeça desse desenho e os move. `Unit.animate()` calcula fase, inclinação e ferramenta;
  `hit_now` marca o instante do golpe, usado para som, poeira e tremor. Monstros bípedes usam o mesmo shader.
- **Costas que faltavam:** `tools/back_frames.gd`, depois de `extract_sprites.gd`; em seguida `tools/polish_sprites.gd`
  tira a sombra pintada e iguala as alturas. `Unit.ARMS` marca braço, ombro e punho de cada desenho.
- **Colisão:** construções via `set_solid`, objetos do cenário via `World.block_prop`; `UnitManager.reroute` refaz
  caminhos cortados por algo novo. Obras não são alvo: os monstros desviam delas.
- **`HeroActions`:** pescar, sentar, acampar e conversar. **`VillageLife`:** estágios, felicidade, pedidos, mercado e vida
  social. Metas e bônus ficam nas constantes do início de cada arquivo e são salvos em `world.life`.
- **Som:** `Sound` (autoload) toca por nome; os arquivos saem de `tools/generate_audio.gd`.
