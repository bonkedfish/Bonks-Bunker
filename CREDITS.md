# Credits — map and data sources

- Map data © OpenStreetMap contributors, available under the Open Database License (ODbL) — https://www.openstreetmap.org/copyright
- Elevation: U.S. Geological Survey 3D Elevation Program (3DEP), public domain — https://www.usgs.gov/3d-elevation-program
- Building footprints: Microsoft Global ML Building Footprints, licensed under CDLA Permissive 2.0 — https://github.com/microsoft/GlobalMLBuildingFootprints
- Textures: Poly Haven (https://polyhaven.com), CC0 1.0 — red_bricks_04, wood_peeling_paint_weathered, weathered_brown_planks, cracked_concrete, pavement_05, road_damaged, concrete_floor_damaged_01, withered_grass, gravel_road, grey_roof_01, leaves_forest_ground (D-129: Cottonmill leaf litter), bark_brown_02, pine_bark (D-130: tree bark) (see assets/textures/manifest.json)
- Tree and bush leaves (D-219): ambientCG (https://ambientcg.com), CC0 1.0 - LeafSet013, LeafSet014, LeafSet016, LeafSet021, LeafSet022, LeafSet023: single leaves cut out and put on drawn twigs by tools/trees/bake_tree_cards.py - assets/nature/trees/tree_cards.png. Tree bark: Poly Haven, CC0 1.0 - bark_brown_02, pine_bark, mixed into one array by tools/trees/bake_bark.py - assets/nature/trees/bark.png. The trees themselves are grown by our own script.
- Models: Poly Haven (https://polyhaven.com), CC0 1.0 — shrub_02, shrub_03, shrub_04, dead_tree_trunk_02, tree_stump_01, grass_medium_02 (see assets/models/manifest.json), covered_car, modular_electricity_poles, street_lamp_01, fire_hydrant, metal_trash_can, concrete_road_barrier, modular_chainlink_fence, old_tyre, rusted_wheel_rim_01, utility_box_01, trashbag, cardboard_box_01, Barrel_01
- Characters: Quaternius (https://quaternius.com) Zombie Apocalypse Kit, CC0 1.0 — assets/characters/zombie_apocalypse_kit/
- Audio (D-077), CC0 1.0 - cut / layered / mixed by tools/audio/build_sounds.py into assets/audio/:
  Kenney (https://kenney.nl) Impact Sounds + RPG Audio; from OpenGameArt.org: "Gunshots" (22 Pistol, 22 Magnum, Unkown),
  "Handgun Reload Sound Effect" (zer0_sol), "Gun reload sounds" (SpringySpringo), "Swishes Sound Pack" (artisticdude),
  "7 Eating Crunches" (StarNinjas), "Apple Bite" (AntumDeluge), "202 More Sound Effects" (drink, cloth, velcro),
  "RPG Sound Pack" (artisticdude: beads, chainmail), "Zippo click sound", "5 Hit Sounds + Dying",
  "Grunts of male death and pain", "80 CC0 RPG SFX" (chains), "Wind" (IgnasD), "wind whoosh loop" (SketchMan3),
  "Crow caw", "Crows singing", "Tree Creaking", "Metal clang sounds" (bart), "Zombies Sound Pack" (artisticdude),
  "Different steps on wood, stone, leaves, gravel and mud" (disc landing / leaves)
- Zombie scare sounds (D-114), made by tools/audio/build_scare_sounds.py: heartbeat and breathing synthesized for this
  game; groans, screams and snarls derived from the "Zombies Sound Pack" moans above (artisticdude, CC0 1.0) —
  assets/audio/zombie_groan, zombie_breath, zombie_scream, zombie_attack, heartbeat
- Characters + animations: Quaternius Universal Base Characters [Standard] and Universal Animation Library [Standard], CC0 1.0 (https://quaternius.itch.io) — assets/characters/ubc/, assets/characters/ual/ (D-058)
- Kenwood Elementary and Centennial pool layouts traced from Esri World Imagery as a reference only (no imagery is shipped)
- Vehicles (D-116), only in releases up to beta2.0 (replaced by our own cars in D-225), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), from Sketchfab, textures reduced to 2K and
  re-oriented / scaled for the game — assets/models/vehicles/:
  "Abandoned Generic Sedan 1 - Game Ready", "Abandoned Generic Sedan 2 - Game Ready", "Crashed Abandoned Car - Game Ready",
  "Rusty Abandoned Truck with Interior - Game Ready" and "Crashed Abandoned Truck - Game Ready" by Rashad Ibrahimli
  (https://sketchfab.com/rashad-ibrahimli); "destroyed pickup blue" by Skeleton_games (https://sketchfab.com/Skeleton_games);
  "Dirty Car - Cadillac 75 Sedan 1953" by ROH3D (https://sketchfab.com/roh3d); "Abandoned Wrecked Bus" by BytesCrafter
  (https://sketchfab.com/BytesCrafter)
- Weapons (D-127), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), from Sketchfab, textures reduced to 1K and
  re-oriented / scaled to real size by tools/weapons/bake_real_weapons.py — assets/weapons/real/:
  "Beretta92FS" by Git4life (https://sketchfab.com/Git4life); "Colt Python .357 Magnum" by Lucas Rodrigues
  (https://sketchfab.com/luccas); "MP5" by Mikey x pc (https://sketchfab.com/mikeyxpc); "Simple old shotgun" by SuperMopsek
  (https://sketchfab.com/pajamakeke); "Sniper Rifle" by Martin Trafas (https://sketchfab.com/Bexxie); "AR-15 (game ready)"
  by IVA (https://sketchfab.com/dxmhl); "Sniper rifle(SVT-38)" by rajibkc (https://sketchfab.com/rajibkc); "Bloody Baseball
  Bat" by Jamie McFarlane (https://sketchfab.com/jamiemcfarlane); "Combat Knife" by xenosmashgames
  (https://sketchfab.com/xenosmashgames); "Fire Axe" by denis_cliofas (https://sketchfab.com/denis_cliofas)
- Player bodies, clothes, hair and skins (D-131): made with MakeHuman 1.3 (makehumancommunity.org); exported models are CC0 1.0 — assets/characters/makehuman_parts/
- Character cloth textures (D-170), CC0 1.0, from Poly Haven (https://polyhaven.com), 1K — assets/characters/cloth/:
  "Cotton Jersey", "Jersey Melange", "Denim Fabric", "Stretch Poplin", "Rough Linen", "Knitted Fleece", "Brown Leather",
  "Fabric Leather 02", "Hessian 230"
- Character hats, goggles and hair (D-170), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), from Sketchfab,
  1K textures, fitted to each head by scripts/visual/character_fit.gd — assets/characters/wear/, assets/characters/hair_cards/:
  "Hard Hat Scan MEDPOLY" by sixonetwo (https://sketchfab.com/evan4129); "Knit Hat - Cap Grey - Beanie" and "Ponytail Hair
  for Character" by Marc Sawyer (https://sketchfab.com/whitewashstudio); "Leather cowboy hat" by weedlog
  (https://sketchfab.com/weedlog); "Simple Baseball Cap" by Rauschkugel (https://sketchfab.com/rauschkugel); "Aviation
  Goggles Revised" by Jayie (https://sketchfab.com/Jayie); "Long reddish hair for game" by CarlosTorresVFX
  (https://sketchfab.com/carlostorresvfx)
- Interior props (D-189), CC0 1.0, from Poly Haven (https://polyhaven.com/models), 1K glTF - assets/props/polyhaven/
  (one folder per model; full list in data/art/prop_catalog.json)
- Fixtures (D-192): Kenney Furniture Kit, Mini Arcade, Car Kit, Survival Kit (https://kenney.nl), CC0 1.0 -
  assets/props/kenney/ (License.txt in each folder)
- More fixtures (D-193): Kenney Mini Shop, Food Kit, Retro Urban Kit, Factory Kit, City Kit Industrial (CC0); single
  models from Poly Pizza (https://poly.pizza), CC0 or CC-BY - authors listed in assets/props/polypizza/CREDITS.txt
  (J-Toastie, TRASH - TANUKI, Eric Wilson, jeremy, MilkAndBanana, Quaternius, CreativeTrio, Poly by Google,
  S. Paul Michael, Don Carson)

## Map data for the LiDAR-measured sites (D-196)
- USGS 3D Elevation Program lidar, project NE_SouthernNE_2018_D19 (public domain, U.S. Geological Survey).
- USGS NAIP aerial imagery via the National Map (public domain).
- OpenStreetMap data (c) OpenStreetMap contributors, ODbL.
- Poly Haven "corrugated_iron_02" texture (CC0).

## Fonts (D-197)
- Google Fonts, SIL Open Font License 1.1 (Apache 2.0 for a few) - assets/fonts/LICENSES.txt lists each family:
  Alfa Slab One, Bebas Neue, Staatliches, Lobster, Pacifico, Lilita One, Overpass, Permanent Marker, Oswald,
  Playfair Display, Black Ops One, Special Elite, Righteous, Monoton, Rye, Anton.

## Dinosaurs (D-197)
- T-Rex, Velociraptor, Triceratops, Stegosaurus by Quaternius (CC0), via Poly Pizza (https://poly.pizza).

## Map data for Yanney Park (D-197, D-219)
- USGS 3DEP lidar tiles 9003 / 9103 (public domain); OpenStreetMap (ODbL); USGS NAIP (public domain). D-219: tree positions from the lidar, garden paths traced from NAIP.
- assets/yanney/flower_atlas.png: our own, modelled and rendered by tools/yanney/build_flower_atlas.py.

## Futsal (D-198)
- Futsal sounds (kick, pass, touch, post, net, whistle) synthesized for this game by tools/audio/build_futsal_sounds.py; boards, cage, body, slide, call and crowd by build_futsal_sounds2.py (D-226).
- Futsal kits (D-226) made from our MakeHuman bodies (CC0) by tools/characters/build_futsal_kit.gd and paint_futsal_kit.py.
- Soccer animations from Adobe Mixamo (assets/characters/mixamo/animations/futsal/, not redistributed; they ship only
  inside the export, like the other Mixamo files).

## Casino and club (D-200 / D-201)
- Playing cards, slot symbols, chips, felt, roulette wheel and layout drawn for this game by
  tools/casino/build_casino_textures.py (DejaVu fonts, Bitstream Vera licence).
- Casino sounds (cards, chips, roulette ball, reels, win chime) and the Sweet Sensations club loop synthesized for this
  game by tools/audio/build_casino_sounds.py and tools/audio/build_club_music.py.
- Dancers and dance clips from Adobe Mixamo (the user's downloads, not redistributed; they ship only inside exports).
- Interior and fabric textures (D-205), CC0 1.0, from Poly Haven (https://polyhaven.com), 2K - assets/textures/:
  grey_plaster_02, grey_plaster, decrepit_wallpaper, dirty_carpet, floor_tiles_06, dark_wooden_planks, concrete_wall_008,
  concrete_floor_worn_001, poly_wool_herringbone, rough_linen, cotton_jersey.
- Kenney kits' texture atlases (D-205), CC0 1.0, Kenney (https://kenney.nl) - assets/props/kenney/<kit>/Textures/.

## Character clothes (D-212)
- Bodies, faces and skins: MakeHuman (http://www.makehumancommunity.org), CC0. Raiders, Suits, survivors and wanderers wear
  items from the MakeHuman community asset packs; refitted, dyed and worn for this game. CC0 items are listed in
  assets/characters/cast/README.md. CC-BY items (https://creativecommons.org/licenses/by/4.0/), changed by us:
  - DredNicolson: drednicolson_short-tail_camo_tee (node/433)
  - Elvaerwyn: elvs_male_coveralls_1 (node/2698), elvs_emt_uniform_jacket_female (node/1960), elvs_emt_uniform_pants_female (node/1959), elvs_hooded_sweat_jacket1 (node/1450), elvs_male_muscle_shirt1 (node/1803), elvs_male_tankshirt1 (node/1804), elvs_male_trouser (node/1796), elvs_male_shirt_untucked_bd1 (node/1800), elvs_short_daisy_hair (node/1860), elvs_maxwell_hair (node/1639)
  - Mathias_Gredal: gredal_gas_mask (node/2715)
  - Mindfront: mindfront_shoes_biker_boots_female (node/623), mindfront_shoes_biker_boots_male (node/624), mindfront_helmet_kz45 (node/1310), mindfront_female_trousers_1 (node/790), mindfront_male_trousers_1 (node/746), mindfront_knitted_sweater_01 (node/660), mindfront_cardigan_long_open_front (node/1528), mindfront_shoes_monk_strap_male (node/622), mindfront_shoes_oxford_male (node/620), mindfront_m_suit_01 (node/390), mindfront_tactical_vest_female (node/847), mindfront_tactical_vest_male (node/848), mindfront_tank_top_01 (node/341), mindfront_male_trousers_2 (node/1497)
  - culturalibre: culturalibre_bandana_mask (node/2483)
  - punkduck: punkduck_male_classic_jeans (node/1655), punkduck_medieval_boots (node/1381), punkduck_sleeveless_shirt (node/440), punkduck_comfortable_sneakers (node/438), punkduck_female_tight_jeans (node/391), punkduck_winter_boots (node/444)
  - The bandana's original is by Tactical_Beard, the gas mask's by MattOades / MattMakesSwords (links in the README).

## The dead of Kearney (D-214)
- Bodies, faces, skins, hair: MakeHuman (http://www.makehumancommunity.org), CC0. Clothes from its community asset packs, refitted, dyed, worn
  and torn; full list in assets/characters/dead/README.md. CC-BY items:
  - Elvaerwyn: elvs_flatshoe_plain1 (node/1713), elvs_hooded_sweat_jacket1 (node/1450), elvs_male_tankshirt1 (node/1804), elvs_male_shirt_tie_tucked1 (node/1799), elvs_male_trouser (node/1796), elvs_male_shirt_untucked_bd1 (node/1800)
  - Mindfront: mindfront_lusekofta (node/1527), mindfront_male_trousers_1 (node/746), mindfront_shoes_oxford_male (node/620)
  - punkduck: punkduck_comfortable_sneakers (node/438), punkduck_winter_boots (node/444)

## Event people and casino / club cast (D-216, assets/characters/cast ev_*, cas_*)
- Made with MakeHuman data (CC0) and community clothes and hair, refitted, dyed, cut and printed for this game; CC-BY items by
  DressUpDoc (dressupdoc_domsjeans1, dressupdoc_sandals1),
  Elvaerwyn (elvs_50s_updo, elvs_braid_bun, elvs_braided_rows, elvs_flatshoe_plain1, elvs_gored_elephant_pants, elvs_halter_style_pantsuit1, elvs_lady_hippy_hair, elvs_male_flip_flop_sandals1, elvs_male_shirt_tie_tucked1, elvs_micky_afro, elvs_ruffle_sleeve_peasant_blouse_1, elvs_that_80s_babe_hair, elvs_wavy_bob),
  Mindfront (mindfront_knitted_sweater_02, mindfront_lusekofta, mindfront_shoes_oxford_female),
  callharvey3d (callharvey3d_harvey_saddleshoes1),
  culturalibre (culturalibre_sneakers),
  janexx (janexx_old_female_sweater),
  punkduck (punkduck_female_half-boots, punkduck_retro_top, punkduck_riding_boots, punkduck_stethoscope, punkduck_tennis_shoes),
  and the items credited for the cast (D-212). Table with links: assets/characters/cast/README.md. Hats, jewellery and props are our own.

## Event people, casino and club cast (D-216)
- Bodies, faces, skins and base clothes: MakeHuman (http://www.makehumancommunity.org), CC0, and the community items named above; prints, hats, props, casino art,
  music and sounds: made for this game by its own scripts.
- Bunge elevator (D-219): "Concrete Wall 006" and "Corrugated Iron 03" by Poly Haven (polyhaven.com), CC0; resized, in `assets/textures/silo_form` and `assets/textures/w_iron_sheet`. Shape and heights measured from USGS 3DEP LiDAR (2021, public domain) and USDA NAIP imagery (public domain).

## Ground plants (D-219)
- assets/plants/ground_plants.png is painted by tools/plants/build_plant_atlas.py from CC0 1.0 scans: ambientCG (https://ambientcg.com) Foliage001-005, LeafSet009, 013, 014, 016,
  021, 022, 023, Bark012; Poly Haven (https://polyhaven.com) shrub_sorrel_01, concrete_wall_006. Corn stalk, ear, cattails and petals are drawn by the script.
- Plant sounds (rustle_grass, rustle_corn, rustle_bush, corn_snap): made for this game by tools/audio/build_plant_sounds.py.

## Dorn, his railgun and relays (D-219)
- Railgun "Q.E.D.", relay, their textures and all sounds: made for this game by its own scripts (tools/weapons/rail_kit.py, build_railgun.py, build_relay.py,
  tools/audio/build_railgun_sounds.py). Dorn's body, skin and base clothes: MakeHuman and the community items credited for the event people; his hair is our own.

## Motorcycles (D-223)
All seven motorcycles (models, badges, plates, clocks, tyre treads) and all their sounds are made by this project's own scripts (tools/vehicles, tools/audio/build_bike_sounds.py). No downloads, no recordings, no real makes.
All abandoned cars since D-225 (models, lettering, plates, clocks) are made by this project's own scripts (tools/vehicles/cars). No downloads, no real makes; the firms on the vans are invented. The D-116 Sketchfab vehicles above are no longer used once the map cells have been reskinned.

## Bomb crater (D-224)
Ground, trucks, bomber, camp, crystals and all its sounds (Geiger clicks, bubbling, eruptions, wave, boulder, the boss's roar) are made by this project's own scripts (tools/landmarks/crater, tools/audio/build_crater_sounds.py). No downloads. The boss wears the game's Warrok body (Adobe Mixamo, not redistributed).

## Hotels (D-226)
All shapes, wallpapers, carpets, stone, signs and pictures of the hotels are made by this project's own scripts (tools/places/build_hotel_textures.py, build_hotel_prints.py), CC0. Lettering: Oswald and the other fonts credited above. No logos, no photographs.
