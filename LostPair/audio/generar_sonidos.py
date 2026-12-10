"""Genera los sonidos originales de LOST PAIR (síntesis con numpy, sin muestras de terceros).

Uso:  python3 audio/generar_sonidos.py        (requiere numpy y ffmpeg con libvorbis)
Escribe audio/*.ogg. Súbelos a Roblox (Studio > Asset Manager > Bulk Import, o Creator Hub > Audio)
y copia cada id en src/Sonidos.lua.
"""
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent
rng = np.random.default_rng(7)


def t(seconds):
    return np.arange(int(SR * seconds)) / SR


def noise(seconds):
    return rng.standard_normal(int(SR * seconds))


def lowpass(x, cutoff):
    # Filtro de un polo, suficiente para dar cuerpo y quitar aspereza.
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bandpass(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


def env(n, attack, decay):
    k = np.arange(n) / SR
    e = np.minimum(k / max(attack, 1e-4), 1.0) * np.exp(-np.maximum(k - attack, 0) / decay)
    return e


def pad(x, seconds):
    out = np.zeros(int(SR * seconds))
    out[: len(x)] += x[: len(out)]
    return out


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def at(x, seconds, total):
    out = np.zeros(int(SR * total))
    i = int(SR * seconds)
    out[i:i + len(x)] += x[: len(out) - i]
    return out


def reverb(x, room=0.25, mix_amount=0.25):
    # Reverberación sencilla: ecos amortiguados de una sala pequeña de madera.
    out = x.copy()
    for delay, gain in ((0.023, 0.5), (0.037, 0.42), (0.053, 0.33), (0.079, 0.25), (0.113, 0.18), (0.157, 0.12)):
        d = int(SR * delay * (room / 0.25))
        echo = np.zeros_like(x)
        echo[d:] = x[:-d] * gain
        out += lowpass(echo, 3500) * mix_amount
    return out


def save(name, x, peak=0.85):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    pcm = (x * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        tmp = f.name
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "6", str(OUT / f"{name}.ogg")], check=True)
    Path(tmp).unlink()
    print(f"{name}.ogg  {len(x) / SR:.2f} s")


def carton_madera():
    # Caja de cartón apoyada sobre el mostrador: golpe grave, nudillo de madera y roce del cartón.
    dur = 0.6
    body = np.sin(2 * np.pi * 95 * t(dur) * (1 - 0.25 * t(dur))) * env(int(SR * dur), 0.002, 0.07)
    knock = bandpass(noise(dur), 250, 900) * env(int(SR * dur), 0.001, 0.035) * 0.9
    wood = np.sin(2 * np.pi * 410 * t(dur)) * env(int(SR * dur), 0.001, 0.05) * 0.25
    flap = at(bandpass(noise(0.08), 1500, 5000) * env(int(SR * 0.08), 0.004, 0.02) * 0.25, 0.035, dur)
    return reverb(mix(body, knock, wood, flap), 0.2, 0.22)


def tapa():
    # La tapa se despega y gira: pequeño "pop" de aire y roce de cartón.
    dur = 0.55
    pop = np.sin(2 * np.pi * 180 * t(0.06)) * env(int(SR * 0.06), 0.001, 0.015)
    rub_env = np.sin(np.linspace(0, np.pi, int(SR * 0.4))) ** 2
    rub = at(bandpass(noise(0.4), 700, 2600) * rub_env * 0.35, 0.05, dur)
    return reverb(mix(pad(pop, dur), rub), 0.2, 0.18)


def papel():
    # Papel de seda que se aparta: crujidos irregulares en agudos.
    dur = 0.5
    base = highpass(noise(dur), 2500)
    crackle = (rng.random(int(SR * dur)) < 0.004) * rng.random(int(SR * dur)) * 4
    crackle = highpass(lowpass(crackle, 9000), 1800)
    shape = np.sin(np.linspace(0, np.pi, int(SR * dur))) ** 1.5
    return reverb((base * 0.25 + crackle) * shape, 0.2, 0.15)


def paso():
    # Un paso suave sobre tarima: talón y ligero roce.
    dur = 0.25
    heel = lowpass(noise(dur), 500) * env(int(SR * dur), 0.002, 0.03) * 2.5
    scuff = at(bandpass(noise(0.07), 900, 3000) * env(int(SR * 0.07), 0.01, 0.025) * 0.3, 0.04, dur)
    return reverb(mix(heel, scuff), 0.2, 0.2)


def registradora():
    # Compra: dos notas de campana cálidas (Do y Mi) y unas monedas.
    dur = 1.0
    out = np.zeros(int(SR * dur))
    for freq, start in ((1046.5, 0.0), (1318.5, 0.09)):
        tone = sum(np.sin(2 * np.pi * freq * h * t(0.8)) / (h * h) for h in (1, 2.01, 3.03))
        out += at(tone * env(int(SR * 0.8), 0.003, 0.22) * 0.5, start, dur)
    for k in range(4):
        coin = np.sin(2 * np.pi * (3100 + 400 * k) * t(0.06)) * env(int(SR * 0.06), 0.001, 0.012)
        out += at(coin * 0.15, 0.2 + k * 0.045, dur)
    return reverb(out, 0.25, 0.25)


def obturador():
    # Foto del móvil: dos clics secos.
    dur = 0.25
    click = bandpass(noise(0.02), 1500, 7000) * env(int(SR * 0.02), 0.0005, 0.004)
    return mix(at(click, 0.0, dur), at(click * 0.7, 0.07, dur))


def toque():
    # Toque de interfaz: clic blando.
    dur = 0.08
    return np.sin(2 * np.pi * 1800 * t(dur)) * env(int(SR * dur), 0.001, 0.012) * 0.5 + bandpass(noise(dur), 2000, 6000) * env(int(SR * dur), 0.0005, 0.004) * 0.3


def especial():
    # Señal de pieza exclusiva: zumbido grave que crece, silencio corto y campanas doradas.
    dur = 3.2
    hum_t = t(1.1)
    hum = (np.sin(2 * np.pi * 55 * hum_t) + 0.5 * np.sin(2 * np.pi * 110.4 * hum_t) + 0.2 * np.sin(2 * np.pi * 164.8 * hum_t))
    hum *= np.linspace(0, 1, len(hum_t)) ** 2 * np.exp(-np.maximum(hum_t - 0.95, 0) / 0.05)
    out = at(hum * 0.6, 0.0, dur)
    for k, (freq, start) in enumerate(((783.99, 1.25), (987.77, 1.33), (1174.66, 1.41), (1567.98, 1.52))):
        tone = sum(np.sin(2 * np.pi * freq * h * t(1.6)) / (h * h) for h in (1, 2.0, 3.01))
        out += at(tone * env(int(SR * 1.6), 0.004, 0.55) * (0.32 - k * 0.04), start, dur)
    shimmer = highpass(noise(1.6), 6000) * env(int(SR * 1.6), 0.3, 0.4) * 0.05
    out += at(shimmer, 1.25, dur)
    return reverb(out, 0.4, 0.35)


def brillo():
    # La luz recorre la luna: barrido brillante hacia arriba.
    dur = 0.9
    k = t(dur)
    freq = 2200 + 3800 * (k / dur) ** 1.5
    phase = 2 * np.pi * np.cumsum(freq) / SR
    sweep = np.sin(phase) * np.sin(np.pi * k / dur) ** 2 * 0.25
    air = bandpass(noise(dur), 4000, 12000) * np.sin(np.pi * k / dur) ** 2 * 0.15
    return reverb(sweep + air, 0.35, 0.3)


def ambiente():
    # Ambiente del taller (bucle de 12 s): sala tranquila, nevera lejana y calle amortiguada.
    dur = 12.0
    k = t(dur)
    room = lowpass(noise(dur), 300) * 0.6
    fridge = (np.sin(2 * np.pi * 60 * k) * 0.08 + np.sin(2 * np.pi * 120 * k) * 0.04)
    street = lowpass(noise(dur), 900) * (0.25 + 0.15 * np.sin(2 * np.pi * k / dur))
    x = room + fridge + street * 0.5
    fade = int(SR * 1.0)  # fundido cruzado para que el bucle no haga clic
    x[:fade] = x[:fade] * np.linspace(0, 1, fade) + x[-fade:] * np.linspace(1, 0, fade)
    return x[:-fade]


if __name__ == "__main__":
    for name, fn in (("carton_madera", carton_madera), ("tapa", tapa), ("papel", papel), ("paso", paso),
                     ("registradora", registradora), ("obturador", obturador), ("toque", toque),
                     ("especial", especial), ("brillo", brillo), ("ambiente", ambiente)):
        save(name, fn(), peak=0.5 if name == "ambiente" else 0.85)
