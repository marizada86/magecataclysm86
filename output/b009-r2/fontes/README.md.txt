# Cataclismo (nome provisório) — PLAN-017

Destrua 80% de uma cidade o mais rápido possível, ganhe dinheiro, compre armas mágicas e melhore-as.

Jogar: abra [o place](output/b009-r2/cataclismo-b009-r2.rbxlx) no Studio e dê Play (F5). Com todas as armas e $1.000.000, sem salvar: [arsenal](output/b009-r2/cataclismo-b009-r2-arsenal.rbxlx).

| Ação | Teclado e mouse | Toque |
| --- | --- | --- |
| Escolher arma | 1 a 6, na ordem de compra | botões de baixo |
| Atacar | clique | toque no alvo |
| Corte gigante | com a espada, segurar 0,7 s e soltar | "Armar corte gigante" e tocar no alvo |
| Varrer com a lança | mover o mouse | arrastar o dedo |
| Loja / cidades | B / C | botões |
| Reiniciar a cidade | R | botão |
| Som / tremor e clarão | M / T | botões |
| FPS e memória | P | — |

## Como funciona

- **Armas:** Cajado do Fogo (inicial), Raio $800, Vento $3.000, Espada $6.000, Meteoro $12.000, Lança $30.000. As três últimas exigem o passe.
- **Upgrades:** dano, tamanho, alcance e recarga, 5 níveis; aba própria por arma. $150, $300, $600, $1.200, multiplicados pela posição na loja.
- **Rodada:** $1 por ponto de resistência; ao chegar em 80%, $200 mais $100 por estrela.
- **Cidades:** Vila do Vale e Reino do Vale grátis; Cidade Moderna e Porto na Neve no passe. No Studio, "Simular game pass" libera sem compra real.
- **Progresso:** DataStore; no Studio sem publicar, vale só na sessão.
- **Sons:** os que já vêm com o Roblox, variando tom e volume.

## Editar

- Cidades: a vila é `Workspace.Mapa`; as outras ficam em `ServerStorage.Cidades` (`assets/map`, `moderna`, `porto`). Depois de editado no Studio, o arquivo é a fonte de verdade: os geradores em `tools/` só sobrescrevem com `--force`.
- Armas: `assets/*.rbxmx`. Números em `src/shared/` (`WeaponStats`, `Shop`, `Cities`, `Config`).
- `Config.TestArsenal` liga o build de teste.

## Gerar e verificar (nesta pasta)

```text
rojo build default.project.json -o output/b009-r2/cataclismo-b009-r2.rbxlx
lune run tests/verify output/b009-r2/cataclismo-b009-r2.rbxlx
lune run tests/shop
lune run tests/round
lune run tests/sim
lune run tests/cities
```

Roteiro do vídeo: [video-roteiro.md](video-roteiro.md).
