# MageCataclysm86 — PLAN-018

Destrua quatro cidades o mais rápido possível, comprando armas mágicas e upgrades no caminho.

Jogar: abra [o place](output/b022-r2/magecataclysm86-b022-r2.rbxlx) no Studio e dê Play (F5). Para testar com $100.000 na run (fora do ranking): [rico](output/b011-r1/cataclismo-b011-r1-rico.rbxlx).

| Ação | Teclado e mouse | Toque |
| --- | --- | --- |
| Escolher arma | 1 a 6, na ordem de compra | botões de baixo |
| Atacar | clique | toque no alvo |
| Corte gigante | com a espada, segurar 0,7 s e soltar | "Armar corte gigante" e tocar no alvo |
| Varrer com a lança | mover o mouse | arrastar o dedo |
| Teleporte (comprado) | Q, no ponto do mouse | botão e depois toque no destino |
| Planar (com as botas) | segurar Espaço no ar | segurar o pulo |
| Loja / cidades | B / C | botões |
| Reiniciar a cidade | R | botão |
| Som / tremor e clarão | M / T | botões |
| FPS e memória | P | — |

## Como funciona

- **Menu:** Jogar (a run), Treino (tudo liberado, cidades à escolha). Skins ainda não existem.
- **Desafios:** uma das seis armas, travada; mesmas quatro fases; upgrades e movimento ficam durante a run.
- **Ranking:** muro na lateral de cada cidade: top 10 da fase e da run, sua posição e seu melhor tempo, por modo e arma. No Studio vale só na sessão.
- **Run:** Vila → Porto na Neve → Reino → Cidade Moderna. Chegar a 80% fecha a fase; armas, upgrades e Marizetes seguem para a próxima fase. Reiniciar a fase tira o tempo da run do ranking.
- **Armas:** Cajado do Fogo (inicial), Raio 700, Vento 1.800, Espada 3.000, Meteoro 4.200, Lança 6.000 Marizetes.
- **Upgrades:** dano, tamanho, alcance e recarga, 5 níveis: 90, 180, 360, 720 Marizetes, multiplicados pela arma. Ficam durante a run.
- **Personagem (aba na loja):** corrida de 32 a 56; Botas de Hermes 900 Marizetes (pulo e planar); Teleporte 1.800 Marizetes (alcance e recarga). Itens e níveis ficam durante a run.
- **Marizetes (o dinheiro):** 1 por ponto de resistência destruída, vezes o multiplicador da cidade (Vila 2, Porto 3, Reino 3,5, Moderna 4); ao fechar a fase, 200 mais 100 por estrela, com o mesmo multiplicador. Uma run completa a 80% e 3 estrelas rende cerca de 51 mil, ~66% do catálogo (78 mil). Nada fica salvo entre runs. O R$ da tela Skins é Robux, outra coisa. Medição: `lune run tests/income`.
- **Sons:** os que já vêm com o Roblox, variando tom e volume.

## Editar

- Cidades: a vila é `Workspace.Mapa`; as outras ficam em `ServerStorage.Cidades` (`assets/map`, `moderna`, `porto`). Depois de editado no Studio, o arquivo é a fonte de verdade: os geradores em `tools/` só sobrescrevem com `--force`.
- Armas: `assets/*.rbxmx`. Números em `src/shared/` (`WeaponStats`, `Shop`, `Cities`, `Config`).
- `Config.TestArsenal` liga o build de teste.

## Gerar e verificar (nesta pasta)

```text
rojo build default.project.json -o output/b022-r2/magecataclysm86-b022-r2.rbxlx
lune run tests/verify output/b022-r2/magecataclysm86-b022-r2.rbxlx
lune run tests/shop
lune run tests/run
lune run tests/round
lune run tests/sim
lune run tests/cities
```

Roteiro do vídeo: [video-roteiro.md](video-roteiro.md).
