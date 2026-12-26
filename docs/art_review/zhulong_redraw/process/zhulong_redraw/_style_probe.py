import sys, base64, json, urllib.request
from pathlib import Path
sys.path.insert(0, r'E:\代码\山海经\_event_ui_preview\zhulong_redraw')
import describe_zhulong as d
base=Path(r'E:\代码\山海经\shanhaifumo\assets\textures\enemies')
for n in ('zhuhuai','changyou'):
    p=base/n/'texture.png'
    b64=base64.b64encode(p.read_bytes()).decode()
    prompt='请用150字以内描述这张游戏敌人立绘的美术风格（画法、线条、上色、材质、完成度、是否写实、是否水墨），只客观描述，不评价角色设定。'
    body={'model':'qwen3-vl-plus','messages':[{'role':'user','content':[{'type':'text','text':prompt},{'type':'image_url','image_url':{'url':'data:image/png;base64,'+b64}}]}],'temperature':0.1,'max_tokens':350}
    req=urllib.request.Request(d.ENDPOINT,data=json.dumps(body).encode(),method='POST',headers={'Authorization':'Bearer '+d.read_key(),'Content-Type':'application/json'})
    with urllib.request.urlopen(req,timeout=180) as r: pay=json.load(r)
    print('====',n,'====')
    print(pay['choices'][0]['message']['content'])
