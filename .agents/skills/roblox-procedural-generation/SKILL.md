---
name: roblox-procedural-generation
description: Gerar mundos, ilhas, biomas, rios, reinos e cidades procedurais no Roblox com seed deterministica. Use para pipeline de geracao (elevacao, temperatura, umidade, bioma, territorio, estradas), chunk streaming, mascaras territoriais, validacao automatizada e geracao em massa de partes sem estourar instancias.
---

# Geracao Procedural de Mundo no Roblox

## Objetivo

Mundo grande, deterministico por seed, barato em instancias e seguro para gameplay
(mascaras territoriais impedem que natureza invada cidade, estrada, dungeon ou arena).

## Regra de ouro

- `math.randomseed(seed)` no inicio de TUDO, uma unica vez, no servidor.
- Mesma seed = mesmo mundo. Seeds diferentes = mundos diferentes.
- Nunca use `Random.new()` sem seed fixa dentro do gerador.
- O cliente NUNCA gera mundo; so recebe o que ja existe replicado.

## Pipeline (ordem obrigatoria)

```
seed
 -> heightmap (Perlin/fBm, N oitavas)
 -> landmass mask (continente vs oceano)
 -> ilhas (centro, raio, pesos de bioma)
 -> temperatura (latitude + altitude)
 -> umidade (ruido independente)
 -> bioma final (tabela temp x umidade)
 -> rios (fluxo do maior para o menor, sem cruzar cidade)
 -> territorio (mascaras com prioridade)
 -> reinos e cidades (Poisson Disk, nao grade)
 -> estradas (A* entre cidades/reinos)
 -> vegetacao e props (respeitando mascaras)
 -> estruturas (dungeons, ruinas, arenas)
 -> validacao automatica
```

Cada etapa depende da anterior. Trocar a ordem quebra o resultado.

## Determinismo

- Indexe mapas de forma consistente: se `heightMap` e 0-based, o consumidor tambem
  deve ser 0-based. Misturar base 0 e base 1 gera bioma deslocado e e a causa mais
  comum de bugs nesse tipo de pipeline.
- Guarde todos os mapas como tabelas planas (`[x * size + z]`) em vez de tabelas
  aninhadas: menos memoria, menos erro de indice, mais rapido.
- Serialize a seed no atributo do mundo para poder reproduzir o mesmo lugar.

## Biomas

| Bioma | Temp | Umidade | Uso |
|---|---|---|---|
| Plains | quente | media | inicio seguro |
| TemperateForest | media | alta | exploracao |
| DenseForest | media | muito alta | labirinto, Pouco sol |
| Swamp | quente | muito alta | agua, tabuas |
| Desert | muito quente | baixa | aberto, landmarks |
| AridCanyons | quente | muito baixa | verticalidade |
| Tundra | frio | baixa | plano, vento |
| SnowyMountains | muito frio | media | picos, cavernas |
| VolcanicLands | muito quente | muito baixa | perigo, lava |
| CorruptedForest | frio | alta | hostil, magico |

Cada bioma precisa de area minima real (ex.: 512x512 studs). Valide isso; nao
confie no peso declarado.

## Mascaras territoriais

Tipos com prioridade: `Ocean < Wilderness < Road < Kingdom < City < Dungeon < BossArena`.
Regra: o tipo de maior prioridade manda. Nenhuma vegetacao, pedra, lago ou montanha
pode nascer dentro de `City`, `Road`, `Dungeon`, `BossArena` ou reino seguro.

## Cidades (nao grade)

- Distribuicao: Poisson Disk Sampling por ilha.
- Layout: grafo de ruas (nos + arestas) e lotes por frente de rua.
- Variedade: tamanho de lote, tipo de predio (`house`, `shop`, `tavern`, `smith`),
  altura e paleta sorteados por seed.
- Cada cidade tem identidade: bioma define material, telhado e landmark central.
- Nunca repita a mesma planta de cidade entre cidades.

## Performance

- `Workspace.StreamingEnabled = true`, `StreamingMinRadius` ~512, `StreamingTargetRadius` ~1024.
- Chunks de 128 ou 256 studs; carregue por distancia no servidor (nunca `Players.LocalPlayer`).
- Um tile = uma Part com textura (Textura/Decal/SurfaceGui), nao milhares de Parts.
- Junte props por `Union`/`Model` e use `Model:PivotTo`.
- Orce: menos de ~50k instancias no mundo inteiro; meça com `#game:GetDescendants()`.
- Nunca gere tudo no `ServerScriptService` no boot: gere por chunk sob demanda.

## Validacao automatica

Sempre valide antes de dizer "pronto":

1. Ilhas: quantidade, raio dentro do intervalo, sem sobreposicao.
2. Biomas: todos os 10 presentes, cada um com area minima.
3. Reinos: 8+ habitados, unicos (sem centros duplicados), mundo devastado separado.
4. Cidades: sem sobreposicao entre si e sem sobrepor estrada/reino.
5. Mascaras: zero props dentro de territorio proibido.
6. Estradas ligadas de ponta a ponta (grafo conexo).
7. Geracao em 10 seeds distintas: sem erro, tempo registrado, biomas presentes.

Reporte metricas reais (tempo, instancias, contagem por bioma). Nunca invente.

## Erros classicos deste tipo de codigo

- Chamar metodo em tabela literal (`node:addConnection(...)` em `{x=,z=}`).
- Ler `heightMap` 1-based de um mapa 0-based.
- Usar `Players.LocalPlayer` em script de servidor (sempre `nil`).
- Requerer modulo e nao usar (warning) ou requerer caminho errado (erro em runtime).
- Gerar partes fora do `Workspace` e esquecer de parenting.
- `math.random` sem seed antes do pipeline.

## Passe obrigatorio antes de entregar

```
stylua src/ && selene src/
```

0 erros e 0 warnings no diretorio tocado. Se nao rodou no Studio, diga que nao rodou.
