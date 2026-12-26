import base64
import json
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
RAW = HERE / "raw"
CRED = Path(r"C:\Users\樱\.dsh\.credentials.yaml")
ENDPOINT = "https://dashscope.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation"


def read_key():
    text = CRED.read_text(encoding="utf-8")
    for name in ("GAN_BAILIAN_API_KEY", "BAILIAN_API_KEY"):
        import re
        m = re.search(r"^\s*" + name + r":\s*[\"']?([^\s\"']+)", text, re.M)
        if m:
            return m.group(1)
    raise SystemExit("no key")


def data_uri(p: Path, mime="image/png"):
    return f"data:{mime};base64," + base64.b64encode(p.read_bytes()).decode("ascii")


def one(tag, prompt, model="qwen-image-3.0", images=None, size="1216*1536", negative=None):
    if images is None:
        images = [RAW / "e.png", RAW / "ref_front.png", RAW / "ref_hind.png"]
    content = [{"image": data_uri(Path(p))} for p in images]
    content.append({"text": prompt})
    params = {"size": size, "prompt_extend": False, "watermark": False}
    if negative:
        params["negative_prompt"] = negative
    body = {"model": model, "input": {"messages": [{"role": "user", "content": content}]}, "parameters": params}
    req = urllib.request.Request(ENDPOINT, data=json.dumps(body, ensure_ascii=False).encode("utf-8"), method="POST",
                                 headers={"Authorization": "Bearer " + read_key(), "Content-Type": "application/json; charset=utf-8"})
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            payload = json.loads(r.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        print("HTTP ERROR", tag, e.code, e.read().decode("utf-8", "replace")[:1200])
        return False
    (RAW / f"{tag}_response.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    print(tag, "elapsed", round(time.time() - t0, 1), "keys", list(payload))
    url = None
    try:
        content_out = payload["output"]["choices"][0]["message"]["content"]
        for c in content_out:
            if isinstance(c, dict):
                for k in ("image", "image_url", "url"):
                    v = c.get(k)
                    if isinstance(v, str) and v.startswith("http"):
                        url = v
                        break
            if url:
                break
    except Exception as e:
        print("parse warning", repr(e))
    if not url:
        print(json.dumps(payload, ensure_ascii=False)[:1500])
        return False
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=180) as r:
        blob = r.read()
    p = RAW / f"{tag}.png"
    p.write_bytes(blob)
    print("saved", p, len(blob))
    return True


NEG = "extra limbs, extra paws, floating paw, paw growing from back or tail, deformed claws, fused claws, missing toes, claw covering face, cloudy limb, text, watermark, logo, border, extra animals"

PROMPT1 = (
    "以图1为底稿做精准修订：只修龙的四条腿，其他尽可能保持图1不走样。图2是前爪造型参考，图3是后爪造型参考（只参考爪腿解剖和弯曲姿态，不要采用参考图的背景、龙头、构图）。"
    "图1现在的前爪位置错：左下方那只大前爪从腰腹侧面长出，显得像错接到身上；另有一只爪在右侧身段上从背面长出。请把两只前爪改到龙头后面的胸肩两侧：肩胛清楚接在颈后胸部下方，上臂从肩下弯，肘部转折自然，前臂向胸腹前下方伸出，爪掌收拢或张开皆可，爪尖朝下略内扣，像图2那样有力度但不僵直；任何一只前爪都不能挡龙头、不能超得比头大很多。"
    "后爪现在更怪：有的像从尾部或者背脊挤出、爪趾与尾毛糊成一团，有的单独悬空像多画了一只爪。请重画两条后腿，像图3那样从下方盘曲躯干的大腿根（髋部）自然长出，大腿丰满、膝向后弯、小腿短、脚掌清晰，钩爪朝下扣，趾根根分开，不能与尾巴或云气粘在一起。"
    "修正后必须恰好是四条腿：两条前腿长在胸肩，两条后腿长在下方髋部，四条腿都各自连接连续清楚；删掉身上所有多余的爪、重复的爪、悬空的孤立爪，让背部、腰侧、尾根平滑无爪。四爪大小与身体比例协调，关节合理，不要畸形，不要挡脸。"
    "龙头、鹿角、长须、双眼神光、红鳞、金色腹甲、墨色鬃毛、身体姿态与S形长躯走向、云气、纯白背景、朱砂水墨重彩画风全部保持图1。仍是同一条龙、同一构图。无文字无水印无印章无边框。"
)
PROMPT2 = (
    "请以图1为底稿修订赤龙立绘，只改腿爪，其余图形、构图、成龙姿态都不变。图2是一只前爪的解剖参考，图3是一只后爪的解剖参考。"
    "图1的问题：前爪的肩错长在腰腹上，位置太低太靠左；另一只前爪像从右侧腰背长出。请把两只前爪重新放到龙头下方、颈后胸肩的左右两侧，肩胛与胸廓相连、上臂粗壮短、前臂清楚、爪掌与五指分明，指尖向下内收，参考图2的屈肘垂爪姿态。不要让前爪遮住龙头或下颌。"
    "图1的两只后爪关节扭曲，爪趾糊在尾毛或云里，还有一只孤立的悬浮爪。请移除多余的悬浮爪，重新画两条后腿，从下腹两侧髋部伸出，大腿肌肉饱满、膝向后方自然弯折、脚踝和爪掌完整，爪尖向下抓握，像图3；绝不能接在尾根、背脊或腰侧，也不能与云雾头发粘连。"
    "最终只有两条前腿+两条后腿，共四爪，连接部位解剖正确。保留图1的龙首、鹿角、长须、眼睛、红鳞、旧金腹甲、鬃毛、盘曲长身、云气、白色背景和原来的画风；不增加其他生物、文字或边框。"
)
PROMPT3 = (
    "基于图1做精细解剖修订，保持同一只龙、同一姿势和同一构图。只修四爪：把错误长在左下腰腹的前爪移到颈后胸肩该有的位置，把另一只错长在右侧身段的前爪也移到胸肩下方。前腿短粗有力，肩部埋入胸肩鳞甲，肘弯合理，前爪向下内扣，可参考图2。"
    "两条后腿重画：改为从下方盘绕躯干的大腿根两侧长出，髋部清楚，腿肌结实，膝向后弯，两只后爪自然下垂并各有清楚分离的爪趾，可参考图3。删除尾根、侧腰、背脊和云雾里所有多余或重复的爪，不留孤立爪。最终恰好可见两条前腿、两条后腿。"
    "保持图1龙首、龙角、长须、眼睛、红鳞、金色腹甲、黑鬃、盘身走势、云气及白底不变。不要文字，不要水印，不要边框，不要西方龙或翼。"
)
PROMPTS = {"r1": PROMPT1, "r2": PROMPT2, "r3": PROMPT3}

if __name__ == "__main__":
    keys = sys.argv[1:] or ["r1"]
    if keys == ["pro"]:
        one("r1_pro", PROMPT1, model="qwen-image-3.0-pro", negative=NEG)
    else:
        for tag in keys:
            model = "qwen-image-3.0-pro" if tag.endswith("_pro") else "qwen-image-3.0"
            base = tag[:-4] if tag.endswith("_pro") else tag
            one(tag, PROMPTS.get(base, PROMPT1), model=model, negative=NEG)
