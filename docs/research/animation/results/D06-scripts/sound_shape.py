"""D06: the shape of sound files in time, in 60-a-second frames: leading silence (first 10 ms
window within 30 dB of the file's loudest window), the loudest 10 ms window, the frame where
the level first comes within 6 dB of that, the strong onsets (a window at least 9 dB louder than
the one 50 ms before it, and within 20 dB of the loudest), and the length. Reads files only.
Usage: python3 -I sound_shape.py file.wav [...]"""
import sys, wave, numpy as np
def load(p):
    with wave.open(p) as w:
        n, ch, sw, sr = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    dt = {1: np.uint8, 2: np.int16, 4: np.int32}[sw]
    x = np.frombuffer(raw, dt).astype(np.float64)
    if sw == 1: x -= 128
    x = x.reshape(-1, ch).mean(axis=1) / float(2 ** (8 * sw - 1))
    return x, sr
F = lambda s: s * 60.0
def main():
  for p in sys.argv[1:]:
      x, sr = load(p)
      win = int(sr * 0.010)
      m = len(x) // win
      if m == 0: continue
      rms = np.sqrt((x[:m * win].reshape(m, win) ** 2).mean(axis=1) + 1e-12)
      db = 20 * np.log10(rms)
      top = db.max(); itop = int(db.argmax())
      lead = int(np.argmax(db > top - 30))
      rise = int(np.argmax(db > top - 6))
      back = 5  # 50 ms
      on = [i for i in range(back, m) if db[i] - db[i - back] >= 9 and db[i] > top - 20 and db[i] >= db[i-1]]
      ons = []
      for i in on:
          if not ons or i - ons[-1] > 8: ons.append(i)
      name = p.split('/')[-1]
      print(f'{name:58s} len {F(len(x)/sr):6.1f}f  start {F(lead*0.01):5.1f}f  within6dB {F(rise*0.01):5.1f}f  loudest {F(itop*0.01):5.1f}f ({top:5.1f} dB)  onsets ' + ' '.join(f'{F(i*0.01):.0f}' for i in ons[:10]))

if __name__ == '__main__':
    main()
