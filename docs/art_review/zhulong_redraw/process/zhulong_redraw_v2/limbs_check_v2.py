from pathlib import Path
from audit_v2 import ask_image

HERE = Path(__file__).resolve().parent
p = HERE / "raw" / "e.png"
q = (
    "请当美术指导，仔细看这张竖幅赤龙立绘（1216×1536），找出肢体结构问题。"
    "请按画面方位回答，不要泛泛而谈：\n"
    "1) 龙头朝哪边？双眼是否都睁开、明亮且看得见？哪只眼暗？\n"
    "2) 从头到尾顺着身体描述走向，尾尖在哪里；躯干有没有自交叠、被云挡或看不清。\n"
    "3) 逐条定位四条腿：每条腿的肩/髋连接在大概哪个区域（如画面左中/右下）、"
    "腿向哪伸、爪子落在哪里、爪趾几根；哪条是前腿哪条是后腿（如果能判断）。"
    "特别指出：有没有哪只前爪显得位置不对（挡脸/悬空/接错/长在错误的躯干位置/方向反）；"
    "有没有哪只后爪长得怪（位置/关节/爪形/尺寸/是否多余/是否与别的结构连在一起/被遮或糊掉）。"
    "4) 尾巴和云雾有没有明显问题？头身比例、构图是否要动？\n"
    "5) 最后用15字以内总结最该修的两处。请具体、300-500字。"
)
for model in ("qwen3-vl-plus", "qwen3.8-omni-flash"):
    try:
        t = ask_image(p, q, model=model)
        print("=====", model, "=====")
        print(t)
        if t:
            (HERE / "raw" / ("e_limbs_" + model.replace(".", "_") + ".txt")).write_text(t, encoding="utf-8")
    except Exception as e:
        print("ERR", model, repr(e))
