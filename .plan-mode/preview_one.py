from PIL import Image
im = Image.open(r"..\山海伏魔录_素材原件\待加入\秘技图标\全服掉线断网重连.png").convert("RGB")
print(im.size)
im.resize((1100, 1100), Image.LANCZOS).save(r".plan-mode\wangyin_full_preview.png")
