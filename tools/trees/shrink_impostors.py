# shrink_impostors - D-219: /tmp/tree_far_big.png + _n_big.png (bake_impostors.tscn) -> assets/nature/trees/tree_far.png, tree_far_n.png at
# half size: colours weighted by alpha, clear pixels filled with the nearest colour (no fringes), alpha a little fuller than the
# mean so that thin crowns do not vanish. Usage: python3 shrink_impostors.py <project dir>   Depends on: numpy, scipy, Pillow.
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

out = sys.argv[1] + "/assets/nature/trees/"
for name in ("tree_far", "tree_far_n"):
    im = Image.open("/tmp/%s_big.png" % name).convert("RGBA"); n = im.size[0] // 2
    a = np.asarray(im, np.float32) / 255
    f = lambda x: x.reshape(n, 2, n, 2, -1).mean((1, 3))
    al = f(a[..., 3:]); col = f(a[..., :3] * a[..., 3:]) / np.maximum(al, 1e-3)
    if name == "tree_far":
        al = np.clip(al * 1.2, 0, 1)
    idx = ndimage.distance_transform_edt(al[..., 0] < .3, return_distances=False, return_indices=True)
    col = np.where(al >= .3, col, col[idx[0], idx[1]])
    if name == "tree_far":
        Image.fromarray((np.concatenate([col, al], 2) * 255).astype(np.uint8), "RGBA").save(out + name + ".png")
    else:
        Image.fromarray((col * 255).astype(np.uint8)).save(out + name + ".png")
