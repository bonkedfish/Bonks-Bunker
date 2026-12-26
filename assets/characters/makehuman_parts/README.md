# MakeHuman character parts (D-131)
CC0 exports from MakeHuman 1.3 (community), all on the "Game engine" skeleton, FBX binary, metres, feet on ground.
- body_<sex>_<build>.fbx: nude base body (skin texture, eyes, eyebrows, eyelashes)
- outfit_<name>_<sex>_<build>.fbx: the same body wearing an outfit (only the clothing meshes are used)
- hair_<name>_<sex>.fbx: a hairstyle on the average body of that sex (only the hair mesh is used)
Textures are written by MakeHuman next to the FBX files (textures/).
- D-212: the outfit_*.fbx here are written by tools/characters/fit_outfits.py from the untouched exports in
  tools/characters/makehuman_exports (clothes moved to the right body, settled, re-weighted, hidden skin cut) and the
  two female_casualsuit diffuse textures by make_tee_texture.py (logo and piping removed, washed out). Still CC0.
