from PIL import Image
import glob, os

BASE = r"..\山海伏魔录_素材原件\待加入\秘技图标"
paths = glob.glob(os.path.join(BASE, "*.png"))
paths += [
    r"assets\textures\roles\yunlan_ultimate.png",
    r"assets\textures\roles\ultimate_button.png",
]
for p in paths:
    im = Image.open(p)
    alpha = im.getchannel("A").getextrema() if "A" in im.getbands() else "no-alpha"
    print(f"{os.path.basename(p)}\t{im.size}\t{im.mode}\talpha={alpha}")
