from pathlib import Path
s = Path('compare_zhulong.py').read_text(encoding='utf-8')
s = s.replace('contact_sheet.jpg', 'contact_sheet_round2.jpg')
s = s.replace('从左到右分别标为c0、c1、c2', '从左到右分别标为c1、c3、c4')
s = s.replace('contact_compare.txt', 'contact_compare_round2.txt')
s = s.replace('这是同一个中国神话题材Boss‘烛龙’的三张候选立绘', '这是第二轮比较：同一个中国神话题材Boss‘烛龙’的三张候选立绘')
print('ready')
Path('_compare_r2_actual.py').write_text(s, encoding='utf-8')
