# /// script
# requires-python = ">=3.10"
# dependencies = ["pedalboard>=0.9", "numpy>=1.24", "scipy>=1.10"]
# ///
"""Measure an exported mix, and the reference tracks and stems given beside it.

usage: analyze.py <mix> [--ref <file>]... [--kick <file> --bass <file>]
  <mix>          the exported mix (any format pedalboard reads: wav, aiff, flac, mp3, m4a)
  --ref <file>   a reference track to compare with; repeatable
  --kick, --bass the kick and bass stems, exported from the same start as each other

Prints one section per check as tab-separated data lines, one column per file:
format, loudness, band balance, low-end mono, stereo phase, kick-bass overlap (when both
stems are given) and export accidents (the mix only). Levels are in dB.
"""

import argparse
import math
import sys

import numpy as np
from pedalboard.io import AudioFile
from scipy import signal

BANDS = [("sub", 20, 60), ("low", 60, 250), ("low-mid", 250, 500),
         ("mid", 500, 2000), ("high-mid", 2000, 6000), ("high", 6000, 20000)]
PHASE_BANDS = [("<120Hz", 0, 120), ("120Hz-2kHz", 120, 2000), (">2kHz", 2000, None)]
THIRD_OCTAVES = [31.5, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400]
SILENCE_DB = -60.0


def db(x, floor=-150.0):
    return max(floor, 10 * math.log10(x)) if x > 0 else floor


def amp_db(x):
    return db(x * x)


def load(path):
    try:
        with AudioFile(path) as f:
            data = f.read(f.frames)
            sr = f.samplerate
            dtype = getattr(f, "file_dtype", "?")
    except Exception as e:  # pedalboard raises plain RuntimeError/ValueError per format
        sys.exit(f"analyze.py: cannot read {path}: {e} — check the path and that the file is audio")
    channels = data.shape[0]
    if channels == 1:
        data = np.vstack([data, data])
    return {"path": path, "x": data[:2].astype(np.float64), "sr": int(sr),
            "channels": channels, "dtype": dtype}


# ITU-R BS.1770 K-weighting, designed per sample rate rather than the fixed 48 kHz table.
def k_weight(x, sr):
    out = x
    for kind, fc, q, gain in (("shelf", 1500.0, 1 / math.sqrt(2), 4.0), ("hp", 38.0, 0.5, 0.0)):
        w0 = 2 * math.pi * fc / sr
        alpha = math.sin(w0) / (2 * q)
        c = math.cos(w0)
        if kind == "shelf":
            a = 10 ** (gain / 40)
            sa = 2 * math.sqrt(a) * alpha
            b = [a * ((a + 1) + (a - 1) * c + sa), -2 * a * ((a - 1) + (a + 1) * c), a * ((a + 1) + (a - 1) * c - sa)]
            den = [(a + 1) - (a - 1) * c + sa, 2 * ((a - 1) - (a + 1) * c), (a + 1) - (a - 1) * c - sa]
        else:
            b = [(1 + c) / 2, -(1 + c), (1 + c) / 2]
            den = [1 + alpha, -2 * c, 1 - alpha]
        out = signal.lfilter(b, den, out, axis=-1)
    return out


def block_loudness(kw, sr, length_s, step_s):
    n, step = int(length_s * sr), int(step_s * sr)
    sq = np.concatenate([np.zeros((kw.shape[0], 1)), np.cumsum(kw * kw, axis=-1)], axis=-1)
    starts = np.arange(0, max(1, kw.shape[-1] - n + 1), step)
    ends = np.minimum(starts + n, kw.shape[-1])
    power = ((sq[:, ends] - sq[:, starts]) / n).sum(axis=0)
    return power


def gated_mean(power, rel_lu):
    p = power[-0.691 + 10 * np.log10(np.maximum(power, 1e-20)) > -70]
    if p.size == 0:
        return None, p
    rel = -0.691 + 10 * math.log10(p.mean()) + rel_lu
    return p, p[-0.691 + 10 * np.log10(p) > rel]


def loudness(a):
    kw = k_weight(a["x"], a["sr"])
    mom = block_loudness(kw, a["sr"], 0.4, 0.1)
    _, gated = gated_mean(mom, -10)
    integrated = -0.691 + db(gated.mean()) if gated is not None and gated.size else None
    st = block_loudness(kw, a["sr"], 3.0, 0.1)
    _, st_gated = gated_mean(st, -20)
    lra = None
    if st_gated is not None and st_gated.size:
        lv = -0.691 + 10 * np.log10(st_gated)
        lra = float(np.percentile(lv, 95) - np.percentile(lv, 10))
    to_lufs = lambda p: -0.691 + db(float(p.max())) if p.size else None
    return {"integrated LUFS": integrated, "short-term max LUFS": to_lufs(st),
            "momentary max LUFS": to_lufs(mom), "LRA LU": lra,
            "sample peak dBFS": amp_db(float(np.abs(a["x"]).max())), "true peak dBTP": true_peak(a)}


# 4x oversampling per BS.1770 Annex 2, in chunks so a long file does not need 4x its memory.
def true_peak(a):
    factor = 4 if a["sr"] < 176400 else 1
    peak, chunk, pad = 0.0, a["sr"] * 10, 256
    for ch in a["x"]:
        for s in range(0, ch.size, chunk):
            lo, hi = max(0, s - pad), min(ch.size, s + chunk + pad)
            up = signal.resample_poly(ch[lo:hi], factor, 1) if factor > 1 else ch[lo:hi]
            core = up[(s - lo) * factor:(min(ch.size, s + chunk) - lo) * factor]
            peak = max(peak, float(np.abs(core).max()))
    return amp_db(peak)


def band_shares(a):
    f, p = signal.welch(a["x"], a["sr"], nperseg=8192, axis=-1)
    p = p.sum(axis=0)
    total = p[(f >= 20) & (f <= 20000)].sum()
    return {name: db(p[(f >= lo) & (f < hi)].sum() / total) for name, lo, hi in BANDS}


def band_filter(x, sr, lo, hi):
    if lo and hi:
        sos = signal.butter(4, [lo, hi], "bandpass", fs=sr, output="sos")
    elif hi:
        sos = signal.butter(4, hi, "lowpass", fs=sr, output="sos")
    else:
        sos = signal.butter(4, lo, "highpass", fs=sr, output="sos")
    return signal.sosfiltfilt(sos, x, axis=-1)


def stereo(a):
    out = {}
    for name, lo, hi in PHASE_BANDS:
        l, r = band_filter(a["x"], a["sr"], lo, hi)
        pl, pr = float(np.mean(l * l)), float(np.mean(r * r))
        mid, side = (l + r) / 2, (l - r) / 2
        corr = float(np.mean(l * r) / math.sqrt(pl * pr)) if pl > 0 and pr > 0 else 1.0
        out[name] = {"correlation": corr,
                     "side/mid dB": db(float(np.mean(side * side))) - db(float(np.mean(mid * mid))),
                     "mono loss dB": db(float(np.mean(mid * mid))) - db((pl + pr) / 2)}
    return out


def negative_windows(a):
    l, r = a["x"]
    n = int(0.4 * a["sr"])
    rows = []
    for s in range(0, l.size - n + 1, n):
        wl, wr = l[s:s + n], r[s:s + n]
        pl, pr = float(np.mean(wl * wl)), float(np.mean(wr * wr))
        if min(pl, pr) <= 10 ** (-50 / 10):
            continue
        rows.append((float(np.mean(wl * wr) / math.sqrt(pl * pr)), s / a["sr"]))
    neg = sorted(r for r in rows if r[0] < 0)
    return len(rows), neg


def third_octave_levels(x, sr):
    mono = x.mean(axis=0)
    f, t, z = signal.stft(mono, sr, nperseg=8192, noverlap=8192 - 1024)
    p = np.abs(z) ** 2
    levels = []
    for c in THIRD_OCTAVES:
        m = (f >= c / 2 ** (1 / 6)) & (f < c * 2 ** (1 / 6))
        levels.append(10 * np.log10(np.maximum(p[m].sum(axis=0), 1e-20)))
    return np.array(levels)


def overlap(kick, bass):
    if kick["sr"] != bass["sr"]:
        sys.exit("analyze.py: the kick and bass stems differ in sample rate — export both at the mix's rate")
    k, b = third_octave_levels(kick["x"], kick["sr"]), third_octave_levels(bass["x"], bass["sr"])
    frames = min(k.shape[1], b.shape[1])
    k, b = k[:, :frames], b[:, :frames]
    k_on, b_on = k > k.max() - 18, b > b.max() - 18
    rows = []
    for i, c in enumerate(THIRD_OCTAVES):
        kick_frames = int(k_on[i].sum())
        both = int((k_on[i] & b_on[i]).sum())
        rows.append((c, float(np.percentile(k[i], 95) - k.max()), float(np.percentile(b[i], 95) - b.max()),
                     100.0 * both / kick_frames if kick_frames else 0.0))
    return rows


def accidents(a):
    x, sr = a["x"], a["sr"]
    out = []
    hot = np.abs(x) >= 0.9999
    runs = []
    for ch, h in enumerate(hot):
        edges = np.diff(np.concatenate([[0], h.astype(np.int8), [0]]))
        starts, ends = np.flatnonzero(edges == 1), np.flatnonzero(edges == -1)
        for s, e in zip(starts, ends):
            if e - s >= 3:
                runs.append((s / sr, ch))
    runs.sort()
    out.append(("clipped runs (3+ samples at full scale)", str(len(runs))))
    if runs:
        out.append(("first clips at s", ", ".join(f"{t:.2f}" for t, _ in runs[:5])))
    over = int((np.abs(x) > 1.0).sum())
    # An integer file's negative full scale reads back just past -1.0, so only a float file can be over.
    if over and str(a["dtype"]).startswith("float"):
        out.append(("samples over 0 dBFS (float file)", str(over)))
    for ch, name in enumerate(("L", "R")):
        out.append((f"DC offset {name} dBFS", f"{amp_db(abs(float(x[ch].mean()))):.1f}"))
    env = np.abs(x).max(axis=0)
    loud = np.flatnonzero(env > 10 ** (SILENCE_DB / 20))
    if loud.size == 0:
        out.append(("silence", "the whole file is below -60 dBFS"))
        return out
    out.append(("leading silence s", f"{loud[0] / sr:.3f}"))
    out.append(("trailing silence s", f"{(env.size - 1 - loud[-1]) / sr:.3f}"))
    out.append(("first sample dBFS", f"{amp_db(float(env[0])):.1f}"))
    out.append(("last sample dBFS", f"{amp_db(float(env[-1])):.1f}"))
    if a["channels"] >= 2 and np.array_equal(x[0], x[1]):
        out.append(("L and R", "identical (mono in a stereo file)"))
    return out


def fmt(v):
    return "-" if v is None else f"{v:.1f}"


def table(title, header, rows):
    print(f"## {title}")
    print("\t".join(header))
    for r in rows:
        print("\t".join(r))
    print()


def main():
    ap = argparse.ArgumentParser(add_help=False)
    ap.add_argument("mix")
    ap.add_argument("--ref", action="append", default=[])
    ap.add_argument("--kick")
    ap.add_argument("--bass")
    try:
        args = ap.parse_args()
    except SystemExit:
        sys.exit("usage: analyze.py <mix> [--ref <file>]... [--kick <file> --bass <file>]")
    if bool(args.kick) != bool(args.bass):
        sys.exit("analyze.py: --kick and --bass go together — give both stems, or neither")

    files = [load(args.mix)] + [load(r) for r in args.ref]
    names = ["mix"] + [f"ref{i + 1}" for i in range(len(args.ref))]
    head = ["metric"] + names

    table("files", ["name", "path", "sample rate", "format", "channels", "seconds"],
          [[n, a["path"], str(a["sr"]), str(a["dtype"]), str(a["channels"]), f"{a['x'].shape[1] / a['sr']:.1f}"]
           for n, a in zip(names, files)])

    louds = [loudness(a) for a in files]
    table("loudness", head, [[k] + [fmt(l[k]) for l in louds] for k in louds[0]])

    shares = [band_shares(a) for a in files]
    rows = []
    for name, lo, hi in BANDS:
        row = [f"{name} {lo}-{hi}Hz"] + [fmt(s[name]) for s in shares]
        if len(files) > 1:
            ref_mean = db(float(np.mean([10 ** (s[name] / 10) for s in shares[1:]])))
            row.append(f"{shares[0][name] - ref_mean:+.1f}")
        rows.append(row)
    table("band balance (dB of the file's total power)", head + (["mix - refs"] if len(files) > 1 else []), rows)

    stereos = [stereo(a) for a in files]
    table("low-end mono (<120Hz)", head,
          [[k] + [fmt(s["<120Hz"][k]) if k != "correlation" else f"{s['<120Hz'][k]:.2f}" for s in stereos]
           for k in ("side/mid dB", "correlation")])

    rows = []
    for band, _, _ in PHASE_BANDS:
        rows.append([f"correlation {band}"] + [f"{s[band]['correlation']:.2f}" for s in stereos])
        rows.append([f"mono loss dB {band}"] + [fmt(s[band]["mono loss dB"]) for s in stereos])
    windows, neg = negative_windows(files[0])
    table("stereo phase", head, rows)
    print("mix 0.4s windows with negative correlation\t"
          f"{len(neg)} of {windows}" + (("\tworst at s " + ", ".join(f"{t:.1f} ({c:.2f})" for c, t in neg[:5])) if neg else ""))
    print()

    if args.kick:
        rows = overlap(load(args.kick), load(args.bass))
        table("kick-bass overlap (1/3 octave; levels dB below each stem's loudest band; "
              "overlap = % of the kick's active frames where the bass is active too)",
              ["band Hz", "kick", "bass", "overlap %"],
              [[f"{c:g}", f"{k:.1f}", f"{b:.1f}", f"{o:.0f}"] for c, k, b, o in rows])

    table("export accidents (mix)", ["check", "value"], [list(r) for r in accidents(files[0])])


if __name__ == "__main__":
    main()
