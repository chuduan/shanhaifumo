from pathlib import Path
s = Path('_compare_r2_actual.py').read_text(encoding='utf-8')
s = s.replace('qwen3-vl-plus', 'qwen3.8-omni-flash')
s = s.replace('contact_compare_round2.txt', 'contact_compare_round2_omni.txt')
Path('_compare_r2_omni_actual.py').write_text(s, encoding='utf-8')
print('ready')
