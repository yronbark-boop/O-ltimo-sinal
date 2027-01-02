"""Gera vozes provisórias (Kokoro, Apache 2.0) e trilha original do jogo.
Uso: python3 -I tools/build_audio.py <pasta com kokoro-v1.0.int8.onnx e voices-v1.0.bin>
Requer kokoro-onnx, soundfile, numpy, scipy e ffmpeg."""
import json, os, subprocess, sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter, fftconvolve

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RATE = 24000
rng = np.random.default_rng(5)

def ogg(path, data, rate=RATE, q=3):
    wav = path + ".wav"
    sf.write(wav, data.astype(np.float32), rate)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
    os.remove(wav)

def reverb(x, seconds, mix):
    n = int(RATE * seconds)
    ir = rng.standard_normal(n) * np.exp(-6.9 * np.arange(n) / n)
    b, a = butter(2, 3500 / (RATE / 2))
    ir = lfilter(b, a, ir); ir /= np.sqrt((ir ** 2).sum())
    wet = fftconvolve(x, ir)
    dry = np.pad(x, (0, len(wet) - len(x)))
    return dry * (1 - mix) + wet * mix

def voices(model_dir):
    from kokoro_onnx import Kokoro
    k = Kokoro(os.path.join(model_dir, "kokoro-v1.0.int8.onnx"), os.path.join(model_dir, "voices-v1.0.bin"))
    lines = {  # clipe: (voz, velocidade, texto, reverberação)
        "helena_01": ("pf_dora", 0.72, "Érick...", 0.40),
        "helena_02": ("pf_dora", 0.82, "Você consegue me ouvir?", 0.32),
        "erick_01": ("pm_alex", 0.88, "Helena? Onde você está?", 0.22),
        "helena_03": ("pf_dora", 0.80, "Não deixe o sinal desaparecer.", 0.32),
    }
    mouth = {}
    for clip, (voice, speed, text, mix) in lines.items():
        x, rate = k.create(text, voice=voice, speed=speed, lang="pt-br")
        assert rate == RATE
        x = x / np.abs(x).max() * 0.85
        # envelope para a boca acompanhar a fala (30 valores por segundo)
        step = RATE // 30
        env = np.array([np.sqrt((x[i:i + step] ** 2).mean()) for i in range(0, len(x), step)])
        mouth[clip] = np.round(np.clip(env / (np.percentile(env, 90) + 1e-9), 0, 1), 2).tolist()
        y = reverb(x, 2.2, mix)
        ogg(os.path.join(ROOT, "audio/dialogue", clip + ".ogg"), y / np.abs(y).max() * 0.9, q=4)
        print(clip, round(len(x) / RATE, 2), "s")
    json.dump(mouth, open(os.path.join(ROOT, "audio/dialogue/mouth.json"), "w"), separators=(",", ":"))

def note(freq, dur, attack, release, partials):
    t = np.arange(int(RATE * dur)) / RATE
    env = np.minimum(t / attack, 1) * np.minimum((dur - t) / release, 1)
    y = sum(a * np.sin(2 * np.pi * freq * m * t + rng.uniform(0, 6)) for m, a in partials)
    return y * env

def add(mix, y, at):
    i = int(at * RATE)
    n = min(len(y), len(mix) - i)
    mix[i:i + n] += y[:n]

def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)

def dream_music():
    """Trilha do sonho: pedal grave, acordes lentos e notas de piano; tensão crescente."""
    m = np.zeros(RATE * 52)
    chords = [[38, 45, 53, 57], [36, 43, 51, 58], [34, 41, 50, 57], [33, 40, 49, 56]]
    for i in range(8):
        for n in chords[i % 4]:
            for detune in (-0.06, 0.06):
                add(m, note(hz(n + detune), 8.5, 3.0, 3.0, [(1, 1), (2, 0.25), (3, 0.08)]) * 0.05 * (0.7 + i * 0.08), i * 6.0)
    for at, n in [(3, 74), (7.5, 69), (10, 70), (15, 65), (19, 74), (22.5, 73), (27, 69), (31, 76), (34, 77), (37, 73), (41, 81), (43.5, 80)]:
        add(m, note(hz(n), 4.0, 0.008, 3.6, [(1, 1), (2, 0.35), (3, 0.12)]) * np.exp(-np.arange(int(RATE * 4)) / RATE * 1.1) * 0.22, at)
    for at in np.arange(26, 50, 1.4):   # pulso grave, como um coração, no fim
        for off, gain in ((0, 1.0), (0.32, 0.6)):
            add(m, note(46, 0.4, 0.01, 0.3, [(1, 1)]) * np.exp(-np.arange(int(RATE * 0.4)) / RATE * 9) * 0.35 * gain * min((at - 24) / 14, 1), at + off)
    m = reverb(m, 3.0, 0.35)[:RATE * 52]
    m[-RATE * 3:] *= np.linspace(1, 0, RATE * 3)
    ogg(os.path.join(ROOT, "audio/music/dream.ogg"), m / np.abs(m).max() * 0.7)

def wake_music():
    m = np.zeros(RATE * 24)
    for at, n in [(1, 62), (3.5, 65), (6, 69), (9, 67), (12.5, 62), (16, 58), (19, 57)]:
        add(m, note(hz(n), 5.0, 0.008, 4.5, [(1, 1), (2, 0.3), (3, 0.1)]) * np.exp(-np.arange(int(RATE * 5)) / RATE * 0.9) * 0.3, at)
    for n in (38, 45):
        add(m, note(hz(n), 23, 5, 6, [(1, 1), (2, 0.2)]) * 0.08, 0)
    m = reverb(m, 2.5, 0.3)[:RATE * 24]
    m[-RATE * 2:] *= np.linspace(1, 0, RATE * 2)
    ogg(os.path.join(ROOT, "audio/music/wake.ogg"), m / np.abs(m).max() * 0.5)

def effects():
    os.makedirs(os.path.join(ROOT, "audio/fx"), exist_ok=True)
    # sinal: bipes distorcidos de um rádio
    m = np.zeros(RATE * 3)
    for i, at in enumerate([0.0, 0.22, 0.44, 0.9, 1.25, 1.6, 2.05, 2.27, 2.49]):
        add(m, note(880, 0.30 if 3 <= i <= 5 else 0.12, 0.005, 0.02, [(1, 1), (2.01, 0.2)]) * 0.4, at)
    b, a = butter(2, [300 / (RATE / 2), 3000 / (RATE / 2)], "band")
    m += lfilter(b, a, rng.standard_normal(len(m))) * 0.07
    ogg(os.path.join(ROOT, "audio/fx/signal.ogg"), reverb(m, 2.0, 0.35) * 0.9)
    t = np.arange(RATE * 2) / RATE   # impacto grave do corte
    hit = np.sin(2 * np.pi * (70 * t - 12 * t * t)) * np.exp(-t * 2.2) + rng.standard_normal(len(t)) * np.exp(-t * 14) * 0.25
    ogg(os.path.join(ROOT, "audio/fx/hit.ogg"), np.clip(hit, -1, 1) * 0.9)
    t = np.arange(int(RATE * 1.6)) / RATE   # respiração ao acordar
    b, a = butter(2, [350 / (RATE / 2), 1800 / (RATE / 2)], "band")
    br = lfilter(b, a, rng.standard_normal(len(t))) * np.sin(np.pi * t / t[-1]) ** 2
    ogg(os.path.join(ROOT, "audio/fx/gasp.ogg"), br / np.abs(br).max() * 0.35)

if len(sys.argv) > 1:
    voices(sys.argv[1])
dream_music(); wake_music(); effects()
