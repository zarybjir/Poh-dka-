#!/usr/bin/env python3
"""Mluvčí MOSS-TTS-Local-Transformer v1.5 (Apache 2.0) na procesoru, ve dvou krocích kvůli paměti. Volá ho hlasy.py a obsazeni.py.
  moss.py generuj zadani.json      [{soubor, text, vzor (kódy .npy nebo null), delka (s nebo null), seed, popis}] -> soubor.npy (zvukové kódy)
  moss.py rozbal a.npy b.npy ...   kódy -> a.wav, b.wav (48 kHz)
  moss.py zakoduj a.wav b.wav ...  nahrávka vzoru -> a.npy, b.npy"""
import json, os, sys, time, warnings
warnings.filterwarnings("ignore"); os.environ["HF_HUB_OFFLINE"] = "1"; os.environ["TRANSFORMERS_VERBOSITY"] = "error"; os.environ["TQDM_DISABLE"] = "1"
import numpy as np
TMP = os.environ.get("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")); M = f"{TMP}/moss-model"; K = f"{TMP}/moss-kodek"; VL = int(os.environ.get("ZVUK_VLAKNA", "2")); DAVKA = int(os.environ.get("ZVUK_DAVKA", "6"))
import torch; torch.set_num_threads(VL); torch.set_grad_enabled(False)
from transformers import AutoConfig, AutoModel, AutoTokenizer
from transformers.dynamic_module_utils import get_class_from_dynamic_module
def procesor(kodek=None):
    P = get_class_from_dynamic_module("processing_moss_tts.MossTTSLocalProcessor", M); return P(tokenizer=AutoTokenizer.from_pretrained(M), audio_tokenizer=kodek, model_config=AutoConfig.from_pretrained(M, trust_remote_code=True))
def kodek(cast):
    k = AutoModel.from_pretrained(K, trust_remote_code=True, codec_weight_dtype="bf16").eval(); setattr(k, "encoder" if cast == "dekoder" else "decoder", torch.nn.ModuleList()); return k
def generuj(Z):
    p = procesor(); m = AutoModel.from_pretrained(M, trust_remote_code=True, dtype=torch.bfloat16, attn_implementation="sdpa").eval(); Z = sorted(Z, key=lambda z: z.get("delka") or len(z["text"])/14); print("model připraven", flush=True)
    for i in range(0, len(Z), DAVKA):
        d = Z[i:i+DAVKA]; t = time.time(); torch.manual_seed(sum(z.get("seed", 1) for z in d))
        zpravy = [[p.build_user_message(text=z["text"], language="Czech", instruction=z.get("popis"), reference=[torch.tensor(np.load(z["vzor"]).astype(np.int64))] if z.get("vzor") else None, tokens=round(z["delka"]*12.5) if z.get("delka") else None)] for z in d]
        b = p(zpravy, mode="generation"); strop = int(max((z.get("delka") or len(z["text"])/8) for z in d)*12.5*1.5) + 20
        o = m.generate(input_ids=b["input_ids"], attention_mask=b["attention_mask"], max_new_tokens=strop, do_sample=True, audio_temperature=d[0].get("teplota", 1.7), audio_top_p=.8, audio_top_k=25, audio_repetition_penalty=1.0)
        for z, (s, kody) in zip(d, o):
            c = kody[s if s > 0 else 0:, 1:]; c = c[(c != m.config.audio_pad_token_id).all(1)]; np.save(z["soubor"], c.numpy().astype(np.int16))
        print(f"{min(i+DAVKA, len(Z))}/{len(Z)}  {time.time()-t:.0f} s", flush=True)
def rozbal(F):
    import soundfile as sf; p = procesor(kodek("dekoder"))
    for f in F: a = p.decode_audio_codes([torch.tensor(np.load(f).astype(np.int64))])[0]; a = a.float().numpy(); a = a.mean(0) if a.ndim > 1 else a; sf.write(f[:-4] + ".wav", a, 48000)
def zakoduj(F):
    p = procesor(kodek("koder"))
    for f in F: np.save(f[:-4] + ".npy", p.encode_audios_from_path([f])[0].cpu().numpy().astype(np.int16))
if __name__ == "__main__": {"generuj": lambda a: generuj(json.load(open(a[0]))), "rozbal": rozbal, "zakoduj": zakoduj}[sys.argv[1]](sys.argv[2:])
