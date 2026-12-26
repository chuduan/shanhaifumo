import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
RAW = HERE / "raw"
RAW.mkdir(parents=True, exist_ok=True)
CRED = Path(os.environ["USERPROFILE"]) / ".dsh" / ".credentials.yaml"
ENDPOINT = "https://dashscope.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation"

PROMPTS = {
    "a": (
        "《山海经》烛龙，终章Boss静态立绘，2D游戏角色原画，中国工笔重彩结合水墨写意，竖幅全身构图，纯白背景。"
        "画面中只有一条完整的朱赤色东方中国龙，不是人，没有人的脸、人的身体或人形躯干。"
        "龙是威严的古龙首：鹿角分枝，长须飘拂，长吻利齿，眉骨高起，两只眼睛大而全睁；"
        "眼睛是整幅画最亮的地方，金黄色竖瞳中心有炽白如烈日的瞳光，目光朝画面右下方看，"
        "从双瞳透出几缕短促的暖金色光芒，照亮身前云缘，像它一睁眼就把云海照成白昼。眼球清晰，两眼都可见。"
        "龙身极长，通体朱砂赤红，鳞片层层叠叠像赤玉；背鬃与鬃毛墨黑中带暗赤，腹甲骨白偏旧金。"
        "龙首位于画面上方偏左，略侧向右下，占画面宽约三分之一；粗壮的颈身从左上一路翻腾而下，"
        "在画面中形成三道巨大蜿蜒的弯折，近处厚实有力，越往远处越细越浅，尾部收尖消失在右下方淡红云气中，让人读出身长千里。"
        "四只龙爪完整，一只前爪探出云层，其余三爪自然收展；无翅膀。"
        "少量淡金和浅墨的云气围绕龙身，云只作衬托，不遮住双眼、头部和主要身段。"
        "背景纯白干净，留白，无钟山，无山，无地面，无太阳圆盘，无月亮，无文字，无印章，无水印，无边框，无其他人物或动物。"
        "主色朱砂红、朱红、墨黑、骨白、旧金。大色块，强剪影，立体光影，笔触细腻，庄严、神秘、有终章领主的压迫感；"
        "不要Q版，不要3D渲染，不要科幻，不要西方龙。"
    ),
    "b": (
        "《山海经》烛龙，中国神话终章Boss立绘，水墨重彩2D原画，竖幅构图，纯白背景。"
        "一条通体朱赤的东方巨龙腾云而起，全龙形态，绝非人面，无任何人形。"
        "龙首在画面上方偏右，四分之三侧脸向左回望，龙首硕大有神威：分叉鹿角如古木，长须飘飞，鳞片密布，吻长牙利，"
        "双眼同时圆睁，双眼清晰可见，虹膜是熔金色，竖瞳细长，瞳心炽白，双眼发出明亮而克制的金色神光，"
        "几条金色光丝从眼中透向前方的云层，所照之处云海变成暖白与浅金，表达“其视乃明”。眼睛不能用火焰或光球替代。"
        "龙身修长伟岸，赤红鳞甲从画面右上蜿蜒至左下，纵贯全幅连折三次，像一道赤色长河；近处身躯厚重，远处尾段明显缩小变细，最后没入淡金云气，"
        "显出千里之躯。结实的四爪与无翼的蛇形长身；一爪向前探出抓住流云，鬃毛为墨黑和深红。"
        "只画朱红、朱砂、炭墨、骨白、旧金；明暗厚重，笔触潇洒但细节清楚。纯白背景，干净留白，"
        "无钟山无山体无地面无日轮无月轮无文字无印章无水印无边框；没有翅膀、没有多个头、没有多余肢体，不是西方龙。"
    ),
    "c": (
        "《山海经》烛龙，终章领主立绘，中国神话题材，朱砂水墨重彩，纯白背景，竖幅构图。"
        "只画一条赤色中国古龙，全部为龙的形象：龙头、龙角、龙须、龙鳞、龙身、四只龙爪，不带丝毫人面孔。"
        "巨龙头在左上，侧首俯视右下；鹿角苍劲、长须飘拂、鬃毛如墨赤色的风；嘴唇紧闭不吐息。"
        "两只龙眼全睁，瞳仁为明亮金白竖瞳，眼内各有一轮小小的赤金色日华，目光炯炯；眼睛外发出几束细而明亮的金色光线，"
        "正照在面前翻涌的云气上，让云缘亮成朝霞金边。全图最亮处只在这双眼睛，不另画太阳或月亮。"
        "龙身是一条极长的赤色蛇形巨龙，浑身覆着厚实有光泽的朱砂红龙鳞，腹甲淡金骨白，鬃毛为深赤墨黑。"
        "身躯从左上龙首向下盘旋，成三个大弯一路贯穿至画面底部，近大远小，近段粗壮，尾段愈远愈细，尾梢在右下角被金色云海轻轻遮住，形成千里之长的感觉。"
        "一只前爪探出，四爪齐全，无翅。四周只有少量半透明的云气随风翻卷，不要遮住龙脸；"
        "不要钟山，不要山，不要地面，不要其他动物、人物，不要文字、印章、水印、边框。"
        "工笔重彩+泼墨，朱红为主色，墨黑、骨白、旧金辅助；厚重、神圣、威严、古典，强轮廓剪影，笔触精细，不是3D渲染，不是Q版，不是西方翼龙。"
    ),
    "d": (
        "《山海经》烛龙，中国神话题材2D游戏终章Boss立绘，工笔重彩结合水墨写意，竖幅构图，纯白背景。"
        "画面里只有一条完整入画的朱赤色东方古龙，绝非人面，没有任何人形；无翼，四只龙爪都有，每爪五趾。"
        "龙首是标准的中国传统龙首：长吻、高眉骨、鹿角、长须、狮鬃，头不要大，约占画面高度的五分之一，颈项修长灵活。"
        "长长的龙身从龙首起在画面里画出五个舒展的大S弯：从上方龙头蜿蜒经过画面中部，最后在右下方收成细长尾尖；"
        "整条身躯贯通上下，头、尾、四爪全部在画内，不被裁切。近处的躯干厚实有分量，越往远处越细，尾端轻盈渐隐，"
        "像一条绵延千里的赤色长河。通体朱砂红鳞，鳞片精细但不过分机械，腹甲骨白带旧金，鬃毛墨黑带暗赤。"
        "两只龙眼都圆睁，清澈的金黄竖瞳，瞳心一点炽白，如两轮小小的朝日；眼睛很亮，眼睛周围的鳞片有金色朝霞辉光，"
        "光晕落在眼前的云气上，把云的边缘映成暖白与浅金，仿佛睁眼即白昼。不要光束，不要激光，不要喷火，不要火球。"
        "云气只画几缕轻淡舒展的流云，放在身体后方，不遮龙身、不遮头尾和四爪。"
        "纯白背景，干净留白；没有钟山，没有山峦，没有地面，没有日轮月轮，没有文字、印章、水印和边框，也没有其他人物或动物。"
        "配色只取朱砂红、朱红、墨黑、骨白、古金；笔触精细，立体感强，剪影鲜明，庄严、古老、有神性，2D手绘精品，非3D、非Q版、非西方龙。"
    ),
    "e": (
        "《山海经》烛龙，朱砂水墨重彩，2D游戏终章领主立绘，竖幅，纯白背景。只画一条赤色东方古龙，全龙形态，无人的面孔，无人的身体。"
        "龙头在左上方，略向右下回眸，龙首大小适中、颈部修长；鹿角、长须、鳞甲、四爪、无翼，龙爪每只五趾。"
        "龙身朱红，腹甲骨白旧金，鬃毛墨黑带赤。修长的龙躯从左上荡出，在画面中连续折出四道开阔的S形大弯，"
        "由近及远逐渐变细，尾尖一直拖到右下角，像一匹迎风铺开的朱砂红绸，长身贯穿画面、读得出身长千里。"
        "四爪展开自然，没有畸形，无翼；躯干不盘成一团，不被云遮住大段，全身完整入画。"
        "两只眼全睁、金白竖瞳，眼中各有一轮小小金日，眼神炯炯；眼眶周围泛出温暖金光，"
        "面前稀薄云海被眼光的朝霞金边映亮，寓意其视乃明。不要光束、不要喷火、不要太阳圆盘。"
        "少量淡墨金云气点缀龙身外围，不画钟山、山体、地面、月亮、文字、印章、水印和边框。"
        "朱砂、赤金、墨黑、骨白，高级古风，细节精致，轮廓清晰，气势恢宏，笔触如古壁画；不是3D渲染，不是Q版，不是西方翼龙。"
    ),
    "f": (
        "《山海经》烛龙，中国神话2D游戏Boss立绘，水墨工笔重彩，纯白背景，竖幅画面。"
        "整个画面只有一条朱赤色的中国古龙：完全龙形，没有人的脸和人身；龙头写实古拙，鹿角长须，长吻利齿，眉骨高起，"
        "龙首小而精致、颈部修长，四爪齐全、无翅；通体朱红鳞甲，朱砂红有深浅层次，腹甲骨白，鬃毛深墨赤，爪尖骨白。"
        "龙身极其修长，呈一条舒展的斜向长弧，从画面左上的龙首沿右下方向一路曲折，四次回环，几乎铺满整个竖幅，"
        "身躯没有盘成团，头、颈、胸、腹、尾段节节可见，远端尾梢越来越细，消失在画面右下角的金色薄云中。"
        "龙头微侧回望，两只眼同时全睁，眼睛是明亮的金色竖瞳，瞳心炽白，双眼像初升的太阳一样亮；紧挨眼睛的云丝和龙眉鳞片被照成朝霞般的暖金色，"
        "整个画面因此仿佛天亮。不要画光束激光，不要火焰，不要另外的太阳和月亮。"
        "少量半透明淡金流云，不挡龙脸、身躯和四爪。纯白背景；没有钟山，没有山，没有地面，没有文字、印章、水印和边框，没有人物或其他动物。"
        "配色克制：朱砂红、朱红、炭墨、骨白、旧金；浓烈大气、典雅、有神威，线条精细流畅，工笔重彩和泼墨结合，完成度极高的中国古典神兽插画。"
        "不要3D质感，不要Q版，不要卡通，不要西方有翼龙。"
    ),
}


def read_key():
    text = CRED.read_text(encoding="utf-8")
    for name in ("GAN_BAILIAN_API_KEY", "BAILIAN_API_KEY"):
        m = re.search(r"^\s*" + name + r":\s*[\"']?([^\s\"']+)", text, re.M)
        if m:
            return m.group(1).strip()
    raise SystemExit("no usable key")


def one(tag, prompt, size):
    body = {
        "model": "qwen-image-3.0",
        "input": {"messages": [{"role": "user", "content": [{"text": prompt}]}]},
        "parameters": {"size": size, "prompt_extend": False, "watermark": False},
    }
    req = urllib.request.Request(
        ENDPOINT,
        data=json.dumps(body, ensure_ascii=False).encode("utf-8"),
        method="POST",
        headers={
            "Authorization": "Bearer " + read_key(),
            "Content-Type": "application/json; charset=utf-8",
        },
    )
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            payload = json.load(r)
    except urllib.error.HTTPError as e:
        print("HTTP ERROR", e.code)
        print(e.read().decode("utf-8", "replace")[:1600])
        return False
    (RAW / f"{tag}_response.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"{tag} response keys={list(payload)} elapsed={time.time()-t0:.1f}s")
    url = None
    try:
        content = payload["output"]["choices"][0]["message"]["content"]
        for c in content:
            if isinstance(c, dict):
                for k in ("image", "image_url", "url"):
                    if isinstance(c.get(k), str) and c[k].startswith("http"):
                        url = c[k]
                        break
            if url:
                break
    except Exception as e:
        print("parse warning", repr(e))
    if not url:
        print(json.dumps(payload, ensure_ascii=False)[:2000])
        return False
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=180) as r:
        blob = r.read()
    p = RAW / f"{tag}.png"
    p.write_bytes(blob)
    print(f"saved {p} ({len(blob)} bytes)")
    try:
        from PIL import Image
        im = Image.open(p)
        print("format", im.format, im.size, im.mode)
    except Exception as e:
        print("image check warning", repr(e))
    return True


if __name__ == "__main__":
    args = sys.argv[1:]
    size = "1216*1536"
    if "--size" in args:
        i = args.index("--size")
        size = args[i + 1]
        del args[i:i + 2]
    for key in args or ["a"]:
        print("generating", key, size)
        one(key, PROMPTS[key], size)
