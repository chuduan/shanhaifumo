from pathlib import Path
from audit_v2 import ask_image

p = Path(__file__).resolve().parent / "out" / "preview_zhulong_v2.png"
q = ("这是给作者审核的1600×960页面。请像校样编辑一样检查：1) 标题、左右两块文字、底部小字有没有被裁切/重叠/乱码？"
     "2) 左边标签是不是‘候选 C’，右边是不是‘候选 E · 推荐首选’？3) 两张420×512龙图是否完整放进米色卡片，没有超出卡片？"
     "4) 快速看这两条龙，哪一条的第一眼中国龙气质更稳？只回答12字以内的建议。200字以内。")
t = ask_image(p, q)
print(t)
(p.with_suffix(".check.txt")).write_text(t or "", encoding="utf-8")
