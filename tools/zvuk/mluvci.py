"""Mluvčí Supertonic 3 (99M parametrů, ONNX, OpenRAIL-M, čeština) na procesoru. Hlas = směs přednastavených stylů, takže nepatří nikomu skutečnému.
rekni("text", {"M1": .7, "F1": .3}, rychlost, seed) -> zvuk 44,1 kHz"""
import os
import numpy as np
TMP = os.environ.get("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")); SR = 44100
_t = None; _s = {}
def _tts():
    global _t
    if _t is None:
        import supertonic.core as k; from supertonic import TTS; k.MIN_SPEED = .4       # dětské hlasy se po zmenšení zrychlí, proto smí model mluvit pomaleji
        _t = TTS(model_dir=f"{TMP}/super", auto_download=False, intra_op_num_threads=int(os.environ.get("ZVUK_VLAKNA", "3")))
    return _t
def styl(smes):
    k = tuple(sorted(smes.items()))
    if k not in _s:
        from supertonic import Style; c = sum(smes.values()); S = [(_tts().get_voice_style(j), v/c) for j, v in k]; _s[k] = Style(sum(s.ttl*v for s, v in S).astype(np.float32), sum(s.dp*v for s, v in S).astype(np.float32))
    return _s[k]
def rekni(text, smes, rychlost=.85, seed=1, kroku=16, pauza=.35):
    np.random.seed(seed % 2**32); w, _ = _tts().synthesize(text, voice_style=styl(smes), total_steps=kroku, speed=rychlost, lang="cs", silence_duration=pauza); return w[0].astype(np.float64)
