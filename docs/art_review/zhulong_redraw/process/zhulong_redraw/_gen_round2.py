import json, sys
sys.path.insert(0, '.')
import gen_zhulong as g
ps = json.loads(open('prompts_round2.json', encoding='utf-8').read())
for i, p in enumerate(ps):
    print('generating', 3 + i)
    g.generate(3 + i, p)
