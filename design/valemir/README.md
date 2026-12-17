# Cartografia de Valemir

A imagem arquipélago de Valemir (`arquipelago-de-valemir.png`, 1536 × 1024) foi fornecida pelo usuário como referência geográfica. O desenho representa a intenção artística. As evidências de implementação são registradas separadamente em PENDENCIAS.md.

O atlas usa X = (px − 650) × 24 e Z = (py − 510) × 24, com sul positivo. Contornos, elevações, limites de biomas e ligações marítimas são aproximações. Os locais com official=false possuem nomes complementares. O Inferno é uma dimensão separada.

## Terreno preservado em 16/12

`TerrenoInicial.rbxm` contém o modelo de referência `Valemir_Terreno_Inicial_v1` sem scripts. A cópia foi conferida contra o Edit do lugar 101664621992799. São 6.490 peças em sete grupos, com piso dos portos em Y=1. SHA-256 `9843bd8262646ffdbbcefa53511d59500ddd1583e72c66c6948335cb1518f4ce`.

Para restaurar em uma cópia de teste vazia, insira o modelo uma única vez em Workspace e confira a existência de um SpawnLocation ancorado próximo a (-1, 0.1, 4). No lugar original o terreno já existe. Não sobreponha outra cópia. O atributo histórico DeslocamentoY do modelo não representa a altura atual. O servidor usa raycasts no piso e aplica (0, -11, 0) às cotas do atlas, sem translação horizontal.

## Exploração

Ao jogar, siga do início até o abrigo, a 105 studs do spawn. A posição preferida fica ao norte. Cada embarque leva a um porto e o poste ao sul do desembarque faz o caminho de volta. As jornadas começam ao norte dos portos.

| Ilha | Porto | Jornada |
|---|---|---|
| Valenor | Porto de Almare | A carta de Cael |
| Hroldar | Cais da Geada | O degelo |
| Sylvaris | Cais das Folhas | A muda de Lunareth |
| Vulkaryn | Cais da Cinza | Ferro de Ashen |
| Serath | Cais do Âmbar | A rota de Namar |
| Miramar | Cais da Maré | A canção das marés |

As descobertas e as jornadas são individuais e duram a sessão. As placas sugerem destinos ligados por estrada. As travessias marítimas usam prompts e carregamento da região de chegada. As estruturas, os embarques e o Inferno são montados pelo servidor durante a partida.
