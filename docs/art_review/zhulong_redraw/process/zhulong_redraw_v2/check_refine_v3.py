import sys
from pathlib import Path
from compare_e_v3 import ask

HERE = Path(__file__).resolve().parent
tag = sys.argv[1]
q = (
    "图1是修改中的赤龙稿r1（前爪位置已改，但肩头有球状鼓包，右下后爪与尾毛糊连）。图2是精修稿" + tag + "。请对比：\n"
    "1) 图2是否仍为同一龙头、同一身体姿态和构图？有没有改坏头身、颜色或画风？\n"
    "2) 图2里四只爪是否仍齐全？两只前爪是否仍位于颈后胸肩、不挡脸、连接自然，肩头球状鼓包有没有消掉？\n"
    "3) 两只后爪是否比图1更清楚自然：与尾毛分离了吗？膝弯、爪趾还怪吗？是否还有多余爪或畸形爪？\n"
    "4) 其他问题；总体图2是否明显比r1更接近可交付？若还差一处，是哪一处？\n"
    "200字以内，客观。"
)
for model in ("qwen3-vl-plus", "qwen3.8-omni-flash"):
    t = ask([HERE / "raw" / "r1.png", HERE / "raw" / f"{tag}.png"], q, model=model)
    print("=====", tag, model, "=====")
    print(t)
    (HERE / "raw" / f"{tag}_vs_r1_{model.replace('.', '_')}.txt").write_text(t or "", encoding="utf-8")
