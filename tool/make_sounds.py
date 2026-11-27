#!/usr/bin/env python3
"""Synthesises the game sound effects into assets/audio/*.wav.

Every sound is generated from scratch (tones, noise and envelopes), so they
are original and free to ship. Run from the project root:

    python3 tool/make_sounds.py
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rng = random.Random(7)


def silence(sec):
    return [0.0] * int(sec * RATE)


def tone(freq, sec, wave_kind='sine', vol=0.5, freq_end=None, attack=0.005, release=None):
    """A tone that can glide from freq to freq_end, with a simple envelope."""
    n = int(sec * RATE)
    out = []
    phase = 0.0
    release = sec * 0.6 if release is None else release
    for i in range(n):
        t = i / RATE
        f = freq if freq_end is None else freq + (freq_end - freq) * (i / n)
        phase += 2 * math.pi * f / RATE
        if wave_kind == 'sine':
            s = math.sin(phase)
        elif wave_kind == 'square':
            s = 1.0 if math.sin(phase) >= 0 else -1.0
            s *= 0.5
        elif wave_kind == 'triangle':
            s = 2 / math.pi * math.asin(math.sin(phase))
        else:  # saw
            s = ((phase / (2 * math.pi)) % 1.0) * 2 - 1
            s *= 0.6
        env = min(1.0, t / attack) if attack > 0 else 1.0
        if t > sec - release:
            env *= max(0.0, (sec - t) / release)
        out.append(s * env * vol)
    return out


def noise(sec, vol=0.5, lowpass=0.3, decay=6.0, sweep=None):
    """Filtered noise with an exponential decay. sweep moves the filter."""
    n = int(sec * RATE)
    out = []
    y = 0.0
    for i in range(n):
        a = lowpass if sweep is None else lowpass + (sweep - lowpass) * (i / n)
        y += a * (rng.uniform(-1, 1) - y)
        env = math.exp(-decay * i / RATE)
        att = min(1.0, i / (0.003 * RATE))
        out.append(y * env * att * vol)
    return out


def mix(*parts):
    n = max(len(p) for p in parts)
    return [sum(p[i] for p in parts if i < len(p)) for i in range(n)]


def seq(*parts):
    out = []
    for p in parts:
        out.extend(p)
    return out


def notes(freqs, each, kind='triangle', vol=0.4, gap=0.0):
    return seq(*[seq(tone(f, each, kind, vol), silence(gap)) for f in freqs])


def save(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    gain = min(1.0, 0.9 / peak)
    path = os.path.join(OUT, name + '.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, s * gain)) * 32767)) for s in samples))


def loopable(samples, fade=0.3):
    """Crossfades the end into the start so the sound loops without a click."""
    n = int(fade * RATE)
    body = samples[:-n]
    tail = samples[-n:]
    for i in range(n):
        a = i / n
        body[i] = body[i] * a + tail[i] * (1 - a)
    return body


def wobble(freq, sec, vol=0.4, freq_end=None, rate=9.0, depth=0.06):
    """A trembling voice-like tone: vibrato plus a soft attack and decay."""
    n = int(sec * RATE)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / RATE
        f = freq if freq_end is None else freq + (freq_end - freq) * (i / n)
        f *= 1 + depth * math.sin(2 * math.pi * rate * t)
        phase += 2 * math.pi * f / RATE
        s = math.sin(phase) * 0.7 + math.sin(phase * 2) * 0.2 + math.sin(phase * 3) * 0.1
        env = min(1.0, t / 0.02) * max(0.0, 1 - t / sec) ** 0.6
        out.append(s * env * vol)
    return out


def scary_sounds():
    """Sounds for the Mystery Stories section."""
    beat = mix(tone(55, 0.12, 'sine', 0.9, 40), noise(0.06, 0.3, 0.15, 30))
    return {
        'heartbeat': seq(beat, silence(0.14), [x * 0.7 for x in beat], silence(0.55)),
        'rain': loopable(mix(noise(4.3, 0.5, 0.5, 0.0), noise(4.3, 0.25, 0.08, 0.0))),
        'wind': loopable([x * (0.6 + 0.4 * math.sin(2 * math.pi * i / (RATE * 2.15))) for i, x in enumerate(noise(4.3, 0.6, 0.02, 0.0, sweep=0.05))]),
        'laugh': seq(*[seq(wobble(f, 0.16, 0.5, f * 0.8, 14, 0.08), silence(0.07)) for f in (980, 920, 860, 800, 700)], silence(0.2)),
        'whisper': seq(noise(0.25, 0.4, 0.7, 3), silence(0.05), noise(0.35, 0.35, 0.65, 2.5, sweep=0.9), silence(0.1)),
        'scare': mix(tone(466, 0.7, 'saw', 0.4), tone(494, 0.7, 'saw', 0.4), tone(1397, 0.5, 'square', 0.2, 1100), noise(0.5, 0.7, 0.8, 4)),
        'fuse': seq(mix(tone(90, 0.12, 'square', 0.5, 60), noise(0.08, 0.6, 0.7, 40)), tone(100, 0.6, 'saw', 0.15)),
        'paper': seq(*[noise(0.05, 0.35, 0.9, 30, sweep=0.6) for _ in range(5)]),
        'lock': seq(noise(0.02, 0.8, 0.95, 120), silence(0.07), mix(noise(0.03, 0.8, 0.9, 90), tone(2200, 0.03, 'square', 0.15))),
        'creak': tone(140, 0.9, 'square', 0.3, 95, attack=0.1),
        'thunder': mix(noise(2.4, 0.8, 0.04, 1.3), noise(0.5, 0.5, 0.3, 5), tone(45, 1.8, 'sine', 0.5, 30)),
    }


def thriller_sounds():
    """Sounds for The Penthouse Fall (modern city thriller)."""
    buzz = mix(tone(150, 0.35, 'square', 0.35), noise(0.35, 0.15, 0.4, 2))
    ring = seq(*[seq(tone(1320, 0.08, 'sine', 0.45), tone(1660, 0.08, 'sine', 0.45)) for _ in range(5)], silence(0.4))
    return {
        'phoneBuzz': seq(buzz, silence(0.12), buzz, silence(0.2)),
        'ringtone': seq(ring, ring),
        'deleting': seq(*[seq(tone(2200, 0.02, 'square', 0.2), silence(0.08)) for _ in range(10)]),
        'city': loopable(mix(noise(4.3, 0.4, 0.03, 0.0), [x * (0.7 + 0.3 * math.sin(2 * math.pi * i / (RATE * 1.7))) for i, x in enumerate(tone(62, 4.3, 'saw', 0.12, attack=0.3, release=0.3))])),
        'boarding': seq(tone(1047, 0.35, 'sine', 0.5), tone(784, 0.35, 'sine', 0.5), tone(659, 0.6, 'sine', 0.5)),
        'shutter': seq(noise(0.03, 0.8, 0.9, 80), silence(0.03), noise(0.04, 0.7, 0.8, 60)),
        'msgSent': noise(0.18, 0.4, 0.1, 10, sweep=0.6),
        'msgPing': seq(tone(1568, 0.07, 'sine', 0.45), tone(2093, 0.14, 'sine', 0.4)),
    }


C5, D5, E5, F5, G5, A5, B5, C6, E6, G6 = 523, 587, 659, 698, 784, 880, 988, 1047, 1319, 1568


def train_rumble():
    """A clack-clack every 0.84 s. The loop is exactly 5 beats (4.2 s); the
    0.3 s the crossfade eats is generated on the same beat phase, so the
    spacing stays even across the seam."""
    beat = seq(mix(tone(70, 0.12, 'sine', 0.8, 45), noise(0.05, 0.4, 0.25, 40)), silence(0.1), mix(tone(62, 0.12, 'sine', 0.7, 42), noise(0.05, 0.35, 0.25, 40)))
    beat = beat + silence(0.84 - len(beat) / RATE)
    total = int(4.5 * RATE)
    pattern = (beat * 6)[:total]
    return loopable(mix(noise(4.5, 0.12, 0.04, 0.0), pattern))


def train_sounds():
    """Sounds for The Night Train."""
    return {
        'caught': mix(tone(220, 0.35, 'saw', 0.4, 90), noise(0.2, 0.6, 0.7, 6), tone(1397, 0.25, 'square', 0.15, 900)),
        # Wheels on the joins: a low clack-clack ... clack-clack, 4.3 s so it loops.
        'trainRumble': train_rumble(),
        'tunnel': [x * math.sin(math.pi * i / (RATE * 2.2)) for i, x in enumerate(mix(noise(2.2, 0.9, 0.06, 0.0, sweep=0.2), tone(55, 2.2, 'saw', 0.3, 80, attack=0.5, release=0.5)))],
        'footsteps': seq(*[seq(mix(tone(90, 0.08, 'sine', 0.8, 55), noise(0.04, 0.3, 0.2, 50)), silence(0.4)) for _ in range(4)], tone(520, 0.5, 'square', 0.18, 330, attack=0.1)),
        'paperSlide': noise(0.4, 0.4, 0.3, 5, sweep=0.8),
        'powerDown': seq(mix(tone(80, 0.12, 'square', 0.7, 50), noise(0.06, 0.6, 0.4, 40)), tone(120, 0.9, 'saw', 0.3, 30)),
        'stationChime': seq(notes([G5, E5, C5], 0.3, 'sine', 0.45), tone(G5 / 2, 0.8, 'sine', 0.45)),
        'radioStatic': mix(noise(1.2, 0.5, 0.8, 0.5), noise(1.2, 0.3, 0.2, 0.0)),
        'whistle': mix(tone(660, 1.0, 'sine', 0.4, 640, attack=0.05, release=0.4), tone(830, 1.0, 'sine', 0.3, 800, attack=0.05, release=0.4)),
        'torchClick': seq(noise(0.015, 0.8, 0.95, 150), silence(0.03), tone(1800, 0.01, 'square', 0.2)),
    }


def kitchen_sounds():
    """Soft, homely sounds for Cooking Stories. Uses its own random source so
    the other sounds stay exactly as they were."""
    krng = random.Random(27)
    birds = []
    for _ in range(9):
        f = krng.uniform(2400, 3600)
        birds += seq(silence(krng.uniform(0.15, 0.5)), *[seq(tone(f, 0.05, 'sine', 0.12, f * 1.15), silence(0.03)) for _ in range(krng.randint(2, 4))])
    cluck = seq(silence(0.4), *[seq(mix(tone(520, 0.05, 'square', 0.08, 420), noise(0.04, 0.08, 0.5, 40)), silence(0.09)) for _ in range(3)])
    ambience = birds + cluck
    pad = int(RATE * 4.3) - len(ambience)
    ambience = ambience + [0.0] * max(pad, 0)
    return {
        'chop': mix(tone(240, 0.05, 'triangle', 0.6, 140), noise(0.05, 0.6, 0.7, 60)),
        'sizzle': [x * (0.7 + 0.3 * math.sin(i / 300)) for i, x in enumerate(noise(0.9, 0.35, 0.9, 1.5))],
        'bubble': seq(*[seq(tone(krng.uniform(300, 520), 0.06, 'sine', 0.4, krng.uniform(700, 1000)), silence(krng.uniform(0.03, 0.12))) for _ in range(5)]),
        'pestle': mix(tone(95, 0.16, 'sine', 0.8, 60), noise(0.07, 0.45, 0.3, 35)),
        'aww': seq(tone(520, 0.22, 'triangle', 0.35, 470), tone(392, 0.4, 'triangle', 0.35, 330)),
        'kampung': loopable(ambience),
    }


def main():
    os.makedirs(OUT, exist_ok=True)
    sounds = {
        # Interface.
        'tap': tone(900, 0.05, 'sine', 0.5, 700),
        'select': tone(660, 0.07, 'triangle', 0.5, 990),
        'error': mix(tone(180, 0.18, 'square', 0.35), tone(140, 0.18, 'square', 0.25)),
        # Rewards.
        'coin': seq(tone(B5, 0.06, 'square', 0.3), tone(E6, 0.16, 'square', 0.3)),
        'star': notes([C6, E6, G6, 2093], 0.05, 'triangle', 0.35),
        'success': notes([C5, E5, G5], 0.08, 'triangle', 0.45) + tone(C6, 0.22, 'triangle', 0.45),
        'win': seq(notes([G5, C6, E6], 0.1, 'square', 0.25), tone(G6, 0.35, 'square', 0.25), silence(0.02)),
        'lose': seq(tone(G5, 0.18, 'triangle', 0.4), tone(E5, 0.18, 'triangle', 0.4), tone(C5, 0.4, 'triangle', 0.4, 480)),
        'gameover': seq(tone(392, 0.2, 'square', 0.25), tone(330, 0.2, 'square', 0.25), tone(262, 0.5, 'square', 0.25, 200)),
        'levelup': notes([C5, E5, G5, C6, E6, G6], 0.06, 'square', 0.25),
        'powerup': tone(300, 0.35, 'square', 0.25, 1200),
        # Actions.
        'pop': mix(tone(500, 0.08, 'sine', 0.6, 1400), noise(0.04, 0.2, 0.5, 40)),
        'merge': seq(tone(400, 0.06, 'sine', 0.5, 900), tone(1200, 0.12, 'sine', 0.4)),
        'place': mix(tone(220, 0.06, 'triangle', 0.6, 160), noise(0.05, 0.3, 0.6, 50)),
        'click': noise(0.03, 0.6, 0.9, 80),
        'flip': noise(0.09, 0.5, 0.25, 25, sweep=0.7),
        'card': mix(noise(0.07, 0.5, 0.5, 30, sweep=0.9), tone(1800, 0.03, 'sine', 0.1)),
        'shuffle': seq(*[noise(0.03, 0.4, 0.6, 60) for _ in range(6)]),
        'dice': seq(*[seq(mix(noise(0.025, 0.6, 0.8, 90), tone(rng.uniform(900, 1600), 0.02, 'square', 0.15)), silence(rng.uniform(0.02, 0.06))) for _ in range(7)]),
        'drop': mix(tone(260, 0.12, 'sine', 0.6, 120), noise(0.06, 0.3, 0.4, 40)),
        'slide': noise(0.12, 0.35, 0.15, 12, sweep=0.4),
        'whoosh': noise(0.35, 0.5, 0.05, 4, sweep=0.5),
        'swing': noise(0.22, 0.45, 0.08, 6, sweep=0.6),
        'jump': tone(300, 0.15, 'square', 0.25, 700),
        'bounce': tone(180, 0.22, 'sine', 0.6, 520),
        'thud': mix(tone(110, 0.18, 'sine', 0.8, 50), noise(0.08, 0.4, 0.2, 30)),
        'hit': mix(tone(320, 0.07, 'square', 0.3, 160), noise(0.06, 0.4, 0.5, 45)),
        'splash': mix(noise(0.5, 0.6, 0.6, 7, sweep=0.15), tone(700, 0.08, 'sine', 0.2, 300)),
        'crash': mix(noise(0.6, 0.7, 0.7, 5, sweep=0.1), tone(90, 0.4, 'sine', 0.5, 40)),
        'explosion': mix(noise(0.8, 0.8, 0.4, 4, sweep=0.05), tone(70, 0.6, 'sine', 0.6, 30)),
        'shoot': tone(1400, 0.1, 'square', 0.2, 300),
        'launch': mix(tone(200, 0.4, 'saw', 0.25, 900), noise(0.4, 0.3, 0.1, 3, sweep=0.5)),
        'punch': mix(tone(150, 0.08, 'square', 0.4, 90), noise(0.05, 0.6, 0.9, 60)),
        'tick': tone(1600, 0.025, 'square', 0.25),
        'eat': seq(noise(0.04, 0.5, 0.7, 50), silence(0.02), noise(0.04, 0.5, 0.6, 50)),
        'pour': seq(*[tone(rng.uniform(500, 900), 0.04, 'sine', 0.3, rng.uniform(900, 1300)) for _ in range(8)]),
        'skid': noise(0.3, 0.4, 0.35, 8, sweep=0.2),
        'engine': mix(tone(90, 0.4, 'saw', 0.3, 130), tone(180, 0.4, 'square', 0.1, 260)),
        'ding': mix(tone(1320, 0.5, 'sine', 0.4), tone(2640, 0.3, 'sine', 0.1)),
        'cheer': seq(noise(0.6, 0.5, 0.35, 2.5), silence(0.01)),
    }
    sounds.update(scary_sounds())
    sounds.update(thriller_sounds())
    sounds.update(train_sounds())
    sounds.update(kitchen_sounds())
    for name, samples in sounds.items():
        save(name, samples)
    print('Wrote %d sounds to %s' % (len(sounds), os.path.normpath(OUT)))


if __name__ == '__main__':
    main()
