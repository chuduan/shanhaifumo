import asyncio, json, os, re, io, sys
import edge_tts

ROOT = r'D:\Program Files (x86)\godot\山海伏魔录'
DATA = json.load(open(os.path.join(ROOT, '.plan-mode', 'ending_data.json'), encoding='utf-8'))
VOICE = 'zh-CN-YunjianNeural'
RATE = '-8%'
PITCH = '-12Hz'

out_dir = os.path.join(ROOT, 'assets', 'audio', 'voice', 'ending')
os.makedirs(out_dir, exist_ok=True)

jobs = []  # (id, text)
jobs.append(('ending_title', DATA['title']))
jobs.append(('ending_prologue', ''.join(DATA['prologue'])))
for ai, act in enumerate(DATA['acts'], 1):
    head_spoken = act['heading'].replace('·', '，')
    jobs.append((f'ending_{ai}_heading', head_spoken))
    for li, line in enumerate(act['lines'], 1):
        jobs.append((f'ending_{ai}_{li}', line))


async def synth(job_id, text, sem):
    path = os.path.join(out_dir, job_id + '.mp3')
    if os.path.exists(path) and os.path.getsize(path) > 1000:
        return
    async with sem:
        for attempt in range(3):
            try:
                c = edge_tts.Communicate(text, voice=VOICE, rate=RATE, pitch=PITCH)
                await c.save(path)
                if os.path.getsize(path) > 1000:
                    print('OK', job_id, len(text))
                    return
            except Exception as e:
                print('retry', job_id, attempt, e)
                await asyncio.sleep(1.5)
        print('FAILED', job_id)

async def main():
    sem = asyncio.Semaphore(3)
    await asyncio.gather(*[synth(jid, txt, sem) for jid, txt in jobs])

asyncio.run(main())

# write narration entries list for audio_manager
lines = []
for jid, _ in jobs:
    lines.append(f'\t"{jid}": "res://assets/audio/voice/ending/{jid}.mp3",')
io.open(os.path.join(ROOT, '.plan-mode', 'ending_narration_entries.txt'), 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
print('jobs', len(jobs), 'files', len(os.listdir(out_dir)))
