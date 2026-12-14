# PROMPT SHEET LEONARDO AI — Expansão do Mundo (Endrew Story)

> Base: "nota prompt" (PROMPT MESTRE — expansão do mundo, reinos, biomas e Inferno).
> Gerado pelo Diretor Visual/Áudio/FX. Entregue os arquivos com o **nome exato** do caminho indicado.

## 0. Como usar (leia antes de gerar)

1. Cole o prompt positivo na caixa de prompt do Leonardo. O **negative prompt global** (abaixo) vai no campo "Negative Prompt" — cole **uma vez**, ele persiste entre gerações.
2. Ajuste **dimensões e modelo** conforme o lote (indicado em cada lote).
3. Gere **4 variações** por prompt e escolha a melhor.
4. **Lotes 1–2 (tiles):** texturas opacas, full-bleed. Se o modelo oferecer a opção **Tiling / Seamless**, ative-a. Depois de baixar, confira o encaixe (deslocar 50% e ver costura) e corrija num editor se precisar.
5. **Lotes 3–6 (sprites/ícones):** o prompt pede fundo **magenta puro #FF00FF**. Use o **Remove Background** do Leonardo Canvas (ou recorte o magenta num editor) e exporte **PNG-32 com transparência**.
6. **Downscale obrigatório** para a dimensão final, com interpolação **nearest neighbor** (mantém o pixel duro). Exemplo com ImageMagick:
   `magick entrada.png -filter point -resize 16x16! saida.png`
7. **Não** use Universal Upscaler em tiles/sprites. Só no mapa-múndi (opcional, 2×).
8. Ordem de prioridade: **Lote 1 → Lote 2 → Lote 3 → Lote 5 → Lote 6 → Lote 4**.

## Configuração global

- **Modelo:** Lucid Origin (alternativa: Phoenix 1.0). Preset de estilo "Pixel Art"/"Retro Game" se disponível.
- **Guidance/Contrast:** médio (4–6). Init/Image Guidance: nenhum.
- **Negative prompt global (cole uma vez):**
  `3d render, photo, realistic, painterly, blurry, soft edges, anti-aliasing, smooth gradients, jpeg artifacts, noise, text, letters, numbers, watermark, signature, frame, border, vignette, isometric view, side view, perspective, depth of field, person, interface, user interface`
- **Paleta de referência:** tons terrosos dessaturados, verdes profundos, azuis frios, marrons apagados. Cores vivas reservadas para magia/lava/cristais (laranja, violeta, ciano). Clima sombrio de fantasia medieval, luz chapada (flat), sem sombras longas.

---

## LOTE 1 — Terrenos tileable (PRIORIDADE MÁXIMA — destrava o mapa base)

Geração: **512×512, AR 1:1**, textura opaca. Final: **16×16, tileable, PNG opaco**.
Todos os prompts já pedem textura sem emenda; o sufixo comum é "seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border".

**1. grass_tile** — `assets/tiles/plains/grass_tile.png`
`seamless tileable top-down 16-bit pixel art grass texture, lush green meadow with small grass blade clusters and subtle color variation, dark medieval fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**2. forest_ground_tile** — `assets/tiles/temperate_forest/forest_ground_tile.png`
`seamless tileable top-down 16-bit pixel art forest floor texture, dark green moss with scattered fallen leaves and tiny twigs, moody medieval fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**3. snow_tile** — `assets/tiles/tundra/snow_tile.png`
`seamless tileable top-down 16-bit pixel art snow texture, white snowfield with pale blue shading and sparse thin ice cracks, cold dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**4. mountain_rock_tile** — `assets/tiles/snowy_mountains/mountain_rock_tile.png`
`seamless tileable top-down 16-bit pixel art rocky mountain ground texture, gray stone with patches of snow settled in crevices, cold dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**5. sand_tile** — `assets/tiles/desert/sand_tile.png`
`seamless tileable top-down 16-bit pixel art desert sand texture, golden sand with subtle wind ripple lines, warm dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**6. canyon_rock_tile** — `assets/tiles/canyons/canyon_rock_tile.png`
`seamless tileable top-down 16-bit pixel art arid canyon rock texture, cracked orange-brown sandstone with darker fissures, warm dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**7. swamp_mud_tile** — `assets/tiles/swamp/swamp_mud_tile.png`
`seamless tileable top-down 16-bit pixel art swamp mud texture, dark murky green-brown wet mud with shallow water sheen patches, gloomy dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**8. corrupted_soil_tile** — `assets/tiles/corrupted_forest/corrupted_soil_tile.png`
`seamless tileable top-down 16-bit pixel art corrupted forest soil texture, dark purple-black earth with faint glowing violet veins, ominous dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**9. ash_ground_tile** — `assets/tiles/volcanic/ash_ground_tile.png`
`seamless tileable top-down 16-bit pixel art volcanic ground texture, black charred rock and gray ash with thin glowing orange lava cracks, dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**10. crystal_ground_tile** — `assets/tiles/crystal_lands/crystal_ground_tile.png`
`seamless tileable top-down 16-bit pixel art crystalline ground texture, pale stone with small glowing cyan and violet crystal veins, magical dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**11. hell_ground_tile** — `assets/tiles/inferno/hell_ground_tile.png`
`seamless tileable top-down 16-bit pixel art hellish ground texture, black scorched earth with bright red-orange lava fissures and tiny ember specks, infernal dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

---

## LOTE 2 — Águas e líquidos tileable

Geração: **512×512, AR 1:1**, opaco. Final: **16×16, tileable, PNG opaco**.

**12. ocean_tile** — `assets/tiles/water/ocean_tile.png`
`seamless tileable top-down 16-bit pixel art deep ocean water texture, dark blue sea with small white wave crests, dark medieval fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**13. shallow_water_tile** — `assets/tiles/water/shallow_water_tile.png`
`seamless tileable top-down 16-bit pixel art shallow river water texture, clear blue-green water with light sand visible beneath and small ripples, dark medieval fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**14. swamp_water_tile** — `assets/tiles/swamp/swamp_water_tile.png`
`seamless tileable top-down 16-bit pixel art stagnant swamp water texture, dark green murky water with algae patches and faint bubbles, gloomy dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**15. lava_tile** — `assets/tiles/volcanic/lava_tile.png`
`seamless tileable top-down 16-bit pixel art molten lava texture, bright orange molten lava with darker cooled crust patterns, dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**16. hell_lava_tile** — `assets/tiles/inferno/hell_lava_tile.png`
`seamless tileable top-down 16-bit pixel art infernal lava texture, deep red blood-hot lava with black crust cracks and floating embers, infernal dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

**17. ice_tile** — `assets/tiles/tundra/ice_tile.png`
`seamless tileable top-down 16-bit pixel art frozen lake ice texture, pale blue ice surface with white cracks and frost patches, cold dark fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border`

---

## LOTE 3 — Vegetação e props (PNG TRANSPARENTE)

Geração: **512×512, AR 1:1**, fundo magenta → recorte. Downscale nearest neighbor para o tamanho final indicado.

**18. tree_oak** — final **32×48** — `assets/sprites/plains/tree_oak.png`
`top-down 16-bit pixel art of a single oak tree with a lush round green canopy and small brown trunk, seen from directly above at a slight angle, dark medieval fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**19. tree_pine** — final **32×48** — `assets/sprites/temperate_forest/tree_pine.png`
`top-down 16-bit pixel art of a single dark green pine tree with layered conical foliage, seen from directly above at a slight angle, moody medieval fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**20. tree_snowy_pine** — final **32×48** — `assets/sprites/tundra/tree_snowy_pine.png`
`top-down 16-bit pixel art of a single pine tree with dark green branches covered in thick white snow, seen from directly above at a slight angle, cold dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**21. tree_dead** — final **32×48** — `assets/sprites/swamp/tree_dead.png`
`top-down 16-bit pixel art of a single gnarled leafless dead tree with twisted gray branches, gloomy dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**22. tree_corrupted** — final **32×48** — `assets/sprites/corrupted_forest/tree_corrupted.png`
`top-down 16-bit pixel art of a single twisted black corrupted tree with violet glowing mist between bare branches, ominous dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**23. cactus** — final **16×32** — `assets/sprites/desert/cactus.png`
`top-down 16-bit pixel art of a single desert cactus with two arms and small spines, warm dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**24. canyon_rock_formation** — final **32×32** — `assets/sprites/canyons/canyon_rock_formation.png`
`top-down 16-bit pixel art of a single weathered orange-brown rock formation with vertical erosion grooves, warm dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**25. large_crystal** — final **16×32** — `assets/sprites/crystal_lands/large_crystal.png`
`top-down 16-bit pixel art of a single large glowing crystal cluster, cyan core with violet facets, magical dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**26. volcanic_rock** — final **16×16** — `assets/sprites/volcanic/volcanic_rock.png`
`top-down 16-bit pixel art of a single jagged black volcanic rock with faint orange ember glow in its cracks, dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**27. bush** — final **16×16** — `assets/sprites/plains/bush.png`
`top-down 16-bit pixel art of a single small round leafy bush, dark medieval fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**28. small_stone** — final **16×16** — `assets/sprites/shared/small_stone.png`
`top-down 16-bit pixel art of a single small gray stone, dark medieval fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**29. fallen_log** — final **32×16** — `assets/sprites/temperate_forest/fallen_log.png`
`top-down 16-bit pixel art of a single fallen mossy log lying horizontally, moody medieval fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**30. swamp_reeds** — final **16×16** — `assets/sprites/swamp/swamp_reeds.png`
`top-down 16-bit pixel art of a small cluster of dark swamp reeds and tall grass tufts, gloomy dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**31. hell_spikes** — final **16×24** — `assets/sprites/inferno/hell_spikes.png`
`top-down 16-bit pixel art of a cluster of black obsidian spikes with faint red glow at the tips, infernal dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

**32. soul_wisp** — final **16×16** — `assets/sprites/inferno/soul_wisp.png`
`top-down 16-bit pixel art of a small floating spectral soul wisp, pale blue-green flame shape with trailing wisps, infernal dark fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`

---

## LOTE 4 — Construções, portos e símbolos (PNG TRANSPARENTE)

Geração: **768×768, AR 1:1**, fundo magenta → recorte. Downscale nearest neighbor.

**33. house_valdoria** — final **64×64** — `assets/sprites/buildings/house_valdoria.png`
`top-down 16-bit pixel art of a small medieval european cottage with stone walls, dark timber frame and steep brown thatched roof, chimney with light smoke, seen from directly above at a slight angle, dark medieval fantasy, flat lighting, crisp pixels, single building centered on a solid pure magenta background, no ground shadow`

**34. fortress_niflheim** — final **96×96** — `assets/sprites/buildings/fortress_niflheim.png`
`top-down 16-bit pixel art of a small stone fortress with two snow-covered towers and icy battlements, banners frozen stiff, seen from directly above at a slight angle, cold dark fantasy, flat lighting, crisp pixels, single building centered on a solid pure magenta background, no ground shadow`

**35. desert_temple** — final **96×96** — `assets/sprites/buildings/desert_temple.png`
`top-down 16-bit pixel art of an ancient buried sandstone temple with a stepped pyramid roof, sun-bleached carvings and half-buried columns, seen from directly above at a slight angle, warm dark fantasy, flat lighting, crisp pixels, single building centered on a solid pure magenta background, no ground shadow`

**36. ruined_castle** — final **96×96** — `assets/sprites/buildings/ruined_castle.png`
`top-down 16-bit pixel art of a ruined medieval castle keep with collapsed walls, broken towers and overgrown vines, gloomy dark fantasy, flat lighting, crisp pixels, single building centered on a solid pure magenta background, no ground shadow`

**37. obsidian_fortress** — final **96×96** — `assets/sprites/buildings/obsidian_fortress.png`
`top-down 16-bit pixel art of a menacing fortress built from black obsidian blocks with red glowing cracks, chained spires and infernal braziers, seen from directly above at a slight angle, infernal dark fantasy, flat lighting, crisp pixels, single building centered on a solid pure magenta background, no ground shadow`

**38. dock** — final **64×48** — `assets/sprites/port/dock.png`
`top-down 16-bit pixel art of a wooden pier dock extending over dark water with mooring posts, ropes and a small crate, dark medieval fantasy, flat lighting, crisp pixels, single object centered on a solid pure magenta background, no ground shadow`

**39. fishing_boat** — final **48×64** — `assets/sprites/port/fishing_boat.png`
`top-down 16-bit pixel art of a small medieval wooden fishing boat with a single mast and furled sail, dark medieval fantasy, flat lighting, crisp pixels, single boat centered on a solid pure magenta background, no water, no ground shadow`

**40. large_ship** — final **96×128** — `assets/sprites/port/large_ship.png`
`top-down 16-bit pixel art of a medieval cargo sailing ship with two masts, rigging and a cabin, weathered dark wood hull, dark medieval fantasy, flat lighting, crisp pixels, single ship centered on a solid pure magenta background, no water, no ground shadow`

**41. flags (5×)** — final **16×24** — `assets/sprites/kingdoms/flag_<ilha>.png`
Template (troque a cor por ilha e gere 1× por variação):
`top-down 16-bit pixel art of a single medieval banner flag hanging from a dark wooden pole, COR textil com bordado simples, dark medieval fantasy, flat lighting, crisp pixels, single sprite centered on a solid pure magenta background, no ground shadow`
- Valdória → azul-marinho com faixa dourada → `flag_valdoria.png`
- Niflheim → branco neve com bordado azul-gelo → `flag_niflheim.png`
- Solária → terracota com sol dourado → `flag_solaria.png`
- Umbrafell → verde-pântano com bordado prateado → `flag_umbrafell.png`
- Ignárion → cinza-obsidiana com losango laranja-brasa → `flag_ignarion.png`

**42. emblems (5×)** — final **24×24** — `assets/sprites/kingdoms/emblem_<ilha>.png`
Template (troque o símbolo e gere 1× por variação):
`16-bit pixel art game emblem of SIMBOLO, simple bold heraldic shape with metallic outline, dark medieval fantasy, flat lighting, crisp pixels, single icon centered on a solid pure magenta background, no text`
- Valdória → wheat sheaf over a sword → `emblem_valdoria.png`
- Niflheim → frost wolf head → `emblem_niflheim.png`
- Solária → radiant sun disc → `emblem_solaria.png`
- Umbrafell → thorned serpent → `emblem_umbrafell.png`
- Ignárion → cracked obsidian heart with ember → `emblem_ignarion.png`

**43. catacomb_entrance** — final **48×48** — `assets/sprites/dungeons/catacomb_entrance.png`
`top-down 16-bit pixel art of an ancient stone catacomb entrance, descending dark stairway between two cracked pillars with a broken arch, gloomy dark fantasy, flat lighting, crisp pixels, single structure centered on a solid pure magenta background, no ground shadow`

**44. hell_portal** — final **32×48** — `assets/sprites/inferno/hell_portal.png`
`top-down 16-bit pixel art of an infernal portal, jagged black stone arch holding a swirling red-orange fiery vortex, chained to the ground with iron spikes, infernal dark fantasy, flat lighting, crisp pixels, single structure centered on a solid pure magenta background, no ground shadow`

---

## LOTE 5 — Inimigos e bosses (PNG TRANSPARENTE)

Geração: **512×512, AR 1:1**, fundo magenta → recorte. Downscale nearest neighbor.
Personagem do jogo tem 16×32 — inimigos comuns seguem essa escala.

**45. goblin_marauder** — final **16×32** — `assets/sprites/enemies/plains/goblin_marauder.png`
`top-down 16-bit pixel art game sprite of a small green goblin marauder with ragged leather armor and a rusty short blade, seen from directly above at a slight angle, dark medieval fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**46. forest_wolf** — final **32×24** — `assets/sprites/enemies/temperate_forest/forest_wolf.png`
`top-down 16-bit pixel art game sprite of a lean gray-brown forest wolf in a low stalking pose, seen from directly above at a slight angle, moody medieval fantasy, flat lighting, crisp pixels, single creature centered on a solid pure magenta background, no ground shadow`

**47. ice_troll** — final **24×32** — `assets/sprites/enemies/tundra/ice_troll.png`
`top-down 16-bit pixel art game sprite of a hulking blue-white ice troll with frost-covered hide and a wooden club, seen from directly above at a slight angle, cold dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**48. yeti_sentinel** — final **24×32** — `assets/sprites/enemies/snowy_mountains/yeti_sentinel.png`
`top-down 16-bit pixel art game sprite of a tall white-furred yeti with long arms and pale blue claws, seen from directly above at a slight angle, cold dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**49. sand_scorpion** — final **24×16** — `assets/sprites/enemies/desert/sand_scorpion.png`
`top-down 16-bit pixel art game sprite of a large desert scorpion with sandy armor plates and raised stinger tail, seen from directly above at a slight angle, warm dark fantasy, flat lighting, crisp pixels, single creature centered on a solid pure magenta background, no ground shadow`

**50. rock_golem** — final **24×32** — `assets/sprites/enemies/canyons/rock_golem.png`
`top-down 16-bit pixel art game sprite of a bulky golem made of stacked cracked orange-brown stones with glowing amber eyes, seen from directly above at a slight angle, warm dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**51. swamp_slime** — final **16×16** — `assets/sprites/enemies/swamp/swamp_slime.png`
`top-down 16-bit pixel art game sprite of a murky green swamp slime blob with darker core and small bubbles, gloomy dark fantasy, flat lighting, crisp pixels, single creature centered on a solid pure magenta background, no ground shadow`

**52. shadow_wisp** — final **16×32** — `assets/sprites/enemies/corrupted_forest/shadow_wisp.png`
`top-down 16-bit pixel art game sprite of a hovering corrupted spirit, tattered dark violet robe with a pale glowing mask face and wispy lower body, ominous dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**53. magma_hound** — final **32×24** — `assets/sprites/enemies/volcanic/magma_hound.png`
`top-down 16-bit pixel art game sprite of a lean hound with cracked black volcanic skin glowing orange between the plates and embers trailing from its jaw, seen from directly above at a slight angle, dark fantasy, flat lighting, crisp pixels, single creature centered on a solid pure magenta background, no ground shadow`

**54. crystal_golem** — final **24×32** — `assets/sprites/enemies/crystal_lands/crystal_golem.png`
`top-down 16-bit pixel art game sprite of a humanoid golem of pale stone overgrown with glowing cyan crystal shards, seen from directly above at a slight angle, magical dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**55. hell_imp** — final **16×32** — `assets/sprites/enemies/inferno/hell_imp.png`
`top-down 16-bit pixel art game sprite of a small red-skinned infernal imp with curved horns, small bat wings and a barbed tail, seen from directly above at a slight angle, infernal dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**56. corrupted_knight** — final **16×32** — `assets/sprites/enemies/devastated_kingdoms/corrupted_knight.png`
`top-down 16-bit pixel art game sprite of a fallen medieval knight in dented dark armor with tattered purple cloak and a notched greatsword, faint violet glow inside the helmet, gloomy dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**57. boss_forest_colossus** — final **64×64** — `assets/sprites/bosses/boss_forest_colossus.png`
`top-down 16-bit pixel art game boss sprite of a colossal treant guardian, mossy bark body with a stern wooden face, antler crown and root fists, seen from directly above at a slight angle, dark medieval fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**58. boss_frost_jotunn** — final **64×64** — `assets/sprites/bosses/boss_frost_jotunn.png`
`top-down 16-bit pixel art game boss sprite of a giant frost jotunn, blue-gray skin with ice armor plates, frozen beard and a massive ice hammer, seen from directly above at a slight angle, cold dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**59. boss_mummy_pharaoh** — final **64×64** — `assets/sprites/bosses/boss_mummy_pharaoh.png`
`top-down 16-bit pixel art game boss sprite of an ancient mummified pharaoh with golden funerary mask, tattered royal wrappings and floating sand swirls, seen from directly above at a slight angle, warm dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**60. boss_swamp_hydra** — final **64×64** — `assets/sprites/bosses/boss_swamp_hydra.png`
`top-down 16-bit pixel art game boss sprite of a three-headed swamp hydra, dark green scaled serpent bodies rising from a murky mass, glowing yellow eyes, seen from directly above at a slight angle, gloomy dark fantasy, flat lighting, crisp pixels, single creature centered on a solid pure magenta background, no ground shadow`

**61. boss_obsidian_titan** — final **64×64** — `assets/sprites/bosses/boss_obsidian_titan.png`
`top-down 16-bit pixel art game boss sprite of a massive titan of black obsidian plates with molten orange glow in every joint and a broken crystal crown, seen from directly above at a slight angle, infernal dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

**62. boss_infernal_overlord** — final **64×96** — `assets/sprites/bosses/boss_infernal_overlord.png`
`top-down 16-bit pixel art game boss sprite of an infernal overlord, towering demon with swept black horns, burning wings, chained obsidian armor and a great flaming greatsword, seen from directly above at a slight angle, infernal dark fantasy, flat lighting, crisp pixels, single character centered on a solid pure magenta background, no ground shadow`

---

## LOTE 6 — UI, mapa e ícones

**63. world_map** — final **896×1152 (AR 3:4)** — `assets/mapa/world_map.png`
Geração: **896×1152, AR 3:4**, imagem OPACA (sem recorte). Universal Upscaler 2× opcional.
`hand-painted fantasy parchment world map of an archipelago of five large organic irregular islands with asymmetric coastlines, islands separated by a dark stormy sea, each island showing distinct terrain regions: green meadows and forests, snowy tundra and mountains, golden desert and canyons, dark swamp and blighted forest, volcanic land with glowing crystals, tiny decorative medieval icons of castles, ports and dungeons scattered around, aged parchment texture, muted dark fantasy colors, top-down 16-bit pixel art, flat lighting, crisp pixels, no text, no labels, no compass letters`

**64. ícones de minimapa (5×)** — final **16×16** — `assets/ui/minimap_<nome>.png`
Template (troque o assunto; gere 1× por ícone):
`16-bit pixel art game map icon of ASSUNTO, simple bold readable silhouette with thin white outline, dark medieval fantasy, flat lighting, crisp pixels, single icon centered on a solid pure magenta background, no text`
- cidade segura → `minimap_city.png` (small walled town)
- catacumba → `minimap_dungeon.png` (skull over dark stairway)
- porto → `minimap_port.png` (anchor over pier)
- zona segura → `minimap_safezone.png` (shield)
- boss → `minimap_boss.png` (horned skull)

**65. ícones de materiais regionais (6×)** — final **16×16** — `assets/ui/icon_<nome>.png`
Mesmo template do item 64:
- minério de ferro → `icon_ore_iron.png` (rough iron ore chunk)
- cristal bruto → `icon_ore_crystal.png` (raw glowing cyan crystal shard)
- ervas → `icon_herb.png` (bunch of dried herbs)
- couro → `icon_leather.png` (rolled leather hide)
- cinza infernal → `icon_hell_ash.png` (small urn of glowing red ash)
- escama de hidra → `icon_scale.png` (dark green scaled hide piece)

**66. ui_frame** — final **48×48 (9-slice: bordas de 12px)** — `assets/ui/ui_frame.png`
Geração: **512×512, AR 1:1**, fundo magenta → recorte.
`16-bit pixel art game UI frame, square dark iron border with subtle medieval engravings and small corner rivets, empty transparent center, dark medieval fantasy, flat lighting, crisp pixels, single frame centered on a solid pure magenta background, no text`

---

## LOTE 7 — VFX (OPCIONAL — preferir gerar por código no jogo)

Partículas (chuva, neve, areia, cinzas, névoa, faíscas mágicas, brasa infernal) são 8×8/16×16 e ficam **melhores geradas por código** (`EditableImage`/partículas), conforme o padrão do projeto. Só peça ao Leonardo se quiser referência visual — nesse caso use o template dos ícones (item 64) com fundo magenta.

---

## Checklist de entrega

- [ ] Lote 1 — 11 terrenos
- [ ] Lote 2 — 6 líquidos
- [ ] Lote 3 — 15 props
- [ ] Lote 4 — 12 construções/portos + 5 bandeiras + 5 emblemas
- [ ] Lote 5 — 12 inimigos + 6 bosses
- [ ] Lote 6 — 1 mapa-múndi + 5 ícones minimapa + 6 ícones materiais + 1 moldura UI
- [ ] Todos com **downscale nearest neighbor** para a dimensão final
- [ ] Sprites com **fundo removido → PNG-32 transparente**
- [ ] Nomes de arquivo exatamente como indicado
