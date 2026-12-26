import asyncio, edge_tts, os
out = r'D:\Program Files (x86)\godot\山海伏魔录\.plan-mode\tts_test.mp3'
async def main():
    c = edge_tts.Communicate("山海伏魔录·终章：烛龙映世，贪妄破太平。", voice="zh-CN-YunjianNeural", rate="-8%", pitch="-10Hz")
    await c.save(out)
    print("saved", os.path.getsize(out))
asyncio.run(main())
