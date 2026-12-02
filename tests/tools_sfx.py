# Gera os efeitos sonoros do jogo (estilo retrô, como o sfxr), em Python puro.
# Uso: python3 tests/tools_sfx.py   -> Assets/Audio/efeitos/*.wav (mono, 44,1 kHz, 16 bits)
# Cada efeito é uma lista de notas: (onda, freq. inicial, freq. final, duração,
# volume, ataque, soltura, vibrato). As ondas são quadrada, triangular, serra,
# seno e ruído; o volume tem envelope linear de ataque e soltura.
import math, os, random, struct, wave

RATE = 44100
OUT = 'Assets/Audio/efeitos'
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def osc(kind, phase, duty=0.5):
    p = phase % 1.0
    if kind == 'square':
        return 1.0 if p < duty else -1.0
    if kind == 'tri':
        return 4 * p - 1 if p < 0.5 else 3 - 4 * p
    if kind == 'saw':
        return 2 * p - 1
    if kind == 'sine':
        return math.sin(2 * math.pi * p)
    raise ValueError(kind)

def note(kind, f0, f1, dur, vol=0.5, attack=0.005, release=0.05, vib=0.0, duty=0.5, slide='exp'):
    n = int(dur * RATE)
    out = []
    phase = 0.0
    noise_val, noise_t = 0.0, 0.0
    rnd = random.Random(int(f0 * 1000 + dur * 100))
    for i in range(n):
        t = i / RATE
        k = i / max(1, n - 1)
        if slide == 'exp' and f0 > 0 and f1 > 0:
            f = f0 * (f1 / f0) ** k
        else:
            f = f0 + (f1 - f0) * k
        if vib:
            f *= 1 + 0.03 * math.sin(2 * math.pi * vib * t)
        if kind == 'noise':
            noise_t += f / RATE
            if noise_t >= 1:
                noise_t -= 1
                noise_val = rnd.uniform(-1, 1)
            s = noise_val
        else:
            phase += f / RATE
            s = osc(kind, phase, duty)
        env = 1.0
        if t < attack:
            env = t / attack
        if dur - t < release:
            env = min(env, max(0.0, (dur - t) / release))
        out.append(s * env * vol)
    return out

def seq(*parts, gap=0.0):
    out = []
    for p in parts:
        if gap < 0 and out:   # gap negativo: sobrepõe a próxima parte
            k = min(len(out), int(-gap * RATE))
            head, tail = p[:k], p[k:]
            for i, v in enumerate(head):
                out[len(out) - k + i] += v
            out += tail
        else:
            out += p + [0.0] * int(max(gap, 0) * RATE)
    return out

def mix(*tracks):
    n = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(n)]

def silence(d):
    return [0.0] * int(d * RATE)

def write(name, samples, gain=0.8):
    peak = max(1e-9, max(abs(s) for s in samples))
    k = gain / peak if peak > gain else 1.0
    path = os.path.join(ROOT, OUT, name + '.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, s * k)) * 32767)) for s in samples))
    print(f'{name}.wav  {len(samples) / RATE:.2f} s')

C5, E5, G5, C6, E6, G6 = 523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0
D5, F5, D6, F4, A4 = 587.33, 698.46, 1174.66, 349.23, 440.0

# Melodia (lista de (freq, duração)) com baixo opcional; notas ligadas e soltura no fim.
def jingle(melody, bass=(), wave='square'):
    mel = []
    for i, (f, d) in enumerate(melody):
        last = i == len(melody) - 1
        mel += note(wave, f, f, d, 0.32, attack=0.004, release=(d * 0.6 if last else 0.02),
                    duty=0.25, vib=(5 if last else 0))
    bas = []
    for f, d in bass:
        bas += note('tri', f, f, d, 0.35, attack=0.004, release=0.05)
    return mix(mel, bas) if bas else mel

SFX = {
    # Interface
    'cursor': lambda: note('square', 1400, 1400, 0.03, 0.35, release=0.02, duty=0.25),
    'confirmar': lambda: seq(note('square', 988, 988, 0.05, 0.4, duty=0.25), note('square', 1319, 1319, 0.08, 0.4, duty=0.25, release=0.06)),
    'voltar': lambda: seq(note('square', 880, 880, 0.05, 0.35, duty=0.25), note('square', 587, 587, 0.08, 0.35, duty=0.25, release=0.06)),
    'menu_abrir': lambda: note('tri', 400, 1200, 0.09, 0.6, release=0.04),
    'pagina': lambda: mix(note('noise', 6000, 2500, 0.12, 0.35, attack=0.01, release=0.09), note('noise', 1800, 1800, 0.06, 0.15)),
    'fala': lambda: note('square', 600, 600, 0.04, 0.3, attack=0.002, release=0.02, duty=0.5),
    'digitar': lambda: mix(note('noise', 9000, 9000, 0.018, 0.25, attack=0.001, release=0.012), note('square', 2200, 2200, 0.012, 0.1, release=0.008)),
    # Campus
    'parede': lambda: mix(note('tri', 140, 70, 0.08, 0.7, release=0.05), note('noise', 800, 300, 0.05, 0.25)),
    'porta': lambda: seq(note('noise', 2500, 900, 0.12, 0.35, attack=0.01), note('tri', 220, 160, 0.1, 0.5, release=0.08)),
    'porta_trancada': lambda: seq(note('square', 180, 180, 0.04, 0.4, duty=0.3), note('square', 160, 160, 0.06, 0.4, duty=0.3), gap=0.03),
    'grama': lambda: note('noise', 4500, 2000, 0.09, 0.25, attack=0.01, release=0.07),
    'encontro': lambda: seq(*[note('square', f, f, 0.05, 0.4, duty=0.25) for f in (659, 880, 1175, 1568)], gap=0.01),
    'luz': lambda: mix(*[seq(silence(i * 0.06), note('sine', f, f * 1.01, 0.5, 0.35, release=0.4, vib=6)) for i, f in enumerate((C6, E6, G6, 2093))]),
    # Batalha
    'lancar': lambda: mix(note('saw', 300, 1500, 0.18, 0.4, release=0.08), note('noise', 3000, 6000, 0.15, 0.15)),
    'acerto': lambda: mix(note('noise', 1500, 300, 0.2, 0.6, attack=0.002, release=0.15), note('square', 220, 80, 0.15, 0.4, duty=0.5)),
    'defesa': lambda: mix(note('sine', 1568, 1568, 0.35, 0.4, release=0.3), note('square', 2350, 2350, 0.25, 0.15, duty=0.12, release=0.22), note('tri', 784, 784, 0.3, 0.3, release=0.25)),
    'erro': lambda: seq(note('square', 220, 200, 0.12, 0.45, duty=0.5), note('square', 160, 140, 0.18, 0.45, duty=0.5, release=0.1), gap=0.02),
    'dica': lambda: seq(note('sine', E6, E6, 0.08, 0.45), note('sine', 2093, 2093, 0.25, 0.45, release=0.2), gap=0.01),
    # Jingles curtos (também como efeito, até termos as músicas)
    'nivel': lambda: seq(*[note('square', f, f, 0.08, 0.35, duty=0.25) for f in (C5, E5, G5)], note('square', C6, C6, 0.3, 0.35, duty=0.25, release=0.2, vib=5)),
    # Jingles: fanfarras curtas com melodia (quadrada) e baixo (triangular).
    'vitoria': lambda: jingle(
        [(G5, .1), (C6, .1), (E6, .1), (G6, .22), (E6, .1), (G6, .5)],
        [(C5 / 2, .32), (G5 / 4, .32), (C5 / 2, .5)]),
    'derrota': lambda: jingle(
        [(G5, .18), (F5, .18), (E5, .18), (D5 * 0.94, .6)],
        [(C5 / 2, .36), (A4 / 2, .36), (F4 / 2, .5)], wave='tri'),
    'simbolos': lambda: mix(
        jingle([(C6, .08), (D6, .08), (E6, .08), (G6, .08), (C6 * 2, .45)],
               [(C5 / 2, .32), (G5 / 2, .45)]),
        seq(silence(.32), *[note('sine', f, f, .4, .12, release=.35, vib=6) for f in (2637, 3136)], gap=-0.3)),
    'missao': lambda: seq(note('square', G5, G5, 0.1, 0.35, duty=0.25), note('square', C6, C6, 0.1, 0.35, duty=0.25), note('square', E6, E6, 0.35, 0.35, duty=0.25, release=0.25, vib=5)),
}

if __name__ == '__main__':
    os.makedirs(os.path.join(ROOT, OUT), exist_ok=True)
    for name, make in SFX.items():
        write(name, make())
