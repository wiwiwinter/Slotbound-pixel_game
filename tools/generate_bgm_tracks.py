import math, os, struct, wave

OUT_DIR = os.path.join("assets", "audio", "bgm")
os.makedirs(OUT_DIR, exist_ok=True)
SR = 22050

def write_loop(filename, notes, bpm, wave_type="square", vol=0.18):
    beat_sec = 60.0 / bpm
    samples = []
    for freq, beats in notes:
        n = int(SR * beat_sec * beats)
        for i in range(n):
            t = i / SR
            env = min(1.0, i / 250.0) * min(1.0, (n - i) / 400.0)
            if freq <= 0:
                val = 0.0
            else:
                phase = 2.0 * math.pi * freq * t
                if wave_type == "square":
                    val = 1.0 if math.sin(phase) >= 0 else -1.0
                elif wave_type == "tri":
                    val = 2.0 * abs(2.0 * (t * freq - math.floor(t * freq + 0.5))) - 1.0
                else:
                    val = math.sin(phase)
                val += 0.35 * math.sin(phase * 0.5)
            s = max(-1.0, min(1.0, val * env * vol))
            samples.append(int(s * 32767))
    path = os.path.join(OUT_DIR, filename)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(struct.pack("<" + "h" * len(samples), *samples))
    print(f"Generated {path} ({len(samples)} samples)")

# Menu: brooding dark-fantasy harp/triangle progression
write_loop("menu_theme.wav", [
    (220.0, 1.0), (261.6, 1.0), (329.6, 1.0), (293.7, 1.0),
    (196.0, 1.0), (246.9, 1.0), (293.7, 1.0), (261.6, 1.0),
], bpm=92, wave_type="tri", vol=0.20)

# Sanctuary: warm peaceful medieval chord loop
write_loop("sanctuary_theme.wav", [
    (261.6, 1.5), (329.6, 0.5), (392.0, 1.0), (329.6, 1.0),
    (293.7, 1.5), (349.2, 0.5), (440.0, 1.0), (392.0, 1.0),
], bpm=84, wave_type="sine", vol=0.22)

# Boss: intense high-tempo minor chiptune drive
write_loop("boss_theme.wav", [
    (146.8, 0.5), (146.8, 0.5), (174.6, 0.5), (220.0, 0.5),
    (207.6, 0.5), (196.0, 0.5), (174.6, 0.5), (164.8, 0.5),
    (146.8, 0.5), (220.0, 0.5), (261.6, 0.5), (293.7, 0.5),
    (261.6, 0.5), (220.0, 0.5), (196.0, 0.5), (174.6, 0.5),
], bpm=148, wave_type="square", vol=0.16)
