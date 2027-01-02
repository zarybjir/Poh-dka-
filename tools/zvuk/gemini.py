"""České hlasy z Gemini TTS (bezplatná vrstva). Jedna žádost = víc vět jedné postavy (dvojice umí jen model gemini-3.1-flash-tts-preview; gemini-3.8-flash-lite-tts čte nahlas i pokyny, nehodí se), nahrávka se podle rozpoznaných slov rozstříhá na věty.
  python gemini.py davky                vypíše dávky a co v nich chybí
  python gemini.py namluv 1 2 [--model=…]   pošle dávky (ukládá surový zvuk do $ZVUK_TMP/gemini, stejná dávka se neposílá dvakrát)
  python gemini.py strihej [1 2]        rozstříhá a uloží game/audio/hlasy/<id>.ogg, vypíše věty, kterým rozpoznávač nerozumí
                                        --do=62: model přečetl dávku dvakrát, bere se jen začátek
                                        --od=31: model přečetl nahlas i pokyny, začátek se zahodí
  python gemini.py evidence             po střihu obnoví záznamy pro kontrola.py
Do služby jdou jen texty z hlasy.json. Klíč doplňuje prostředí (GEMINI_API_KEY). Útrata se počítá v ucet.json, nad STROP se nic neposílá."""
import base64, difflib, hashlib, json, os, re, sys, unicodedata, urllib.error, urllib.request
STROP = 2.2; CENA = 9e-6; TMP = os.environ.get("ZVUK_TMP", os.path.expanduser("~/.cache/ztracene-barvy-zvuk")) + "/gemini"; os.makedirs(TMP, exist_ok=True)
AUDIO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/audio"); H = json.load(open(f"{AUDIO}/hlasy.json"))
P = {  # postava: (hlas, popis pro režii)
 "vypravec": ("Charon", "the narrator, a kind old grandfather telling a bedtime story. Warm, deep, expressive, playful, unhurried; when interrupted he is offended, near the end he becomes dark and then moved"),
 "jiskra": ("Leda", "Jiskra, a tiny glowing fairy who guides children. Bright, warm, cheerful girlish voice, encouraging, calm clear pace"),
 "kankal": ("Puck", "Kaňkal, a small ink goblin, cheeky rascal with a soft heart. Young, slightly raspy, higher male voice, sincere and quiet when he confides"),
 "jezibaba": ("Gacrux", "a very old granny, over eighty. Creaky, cracked, raspy, trembling elderly voice, sly but kind-hearted, slower pace"),
 "sova": ("Vindemiatrix", "a wise old owl. Slow, soft, low female voice, hooting on 'hú', riddles told mysteriously"),
 "zajic": ("Achird", "an unlucky but kind hare. Young, higher, friendly male voice, sighing"),
 "zaba": ("Zubenelgenubi", "a fat old frog. Croaky, throaty, comical voice"),
 "mysak": ("Sadachbia", "a tiny quick mouse. Very high, squeaky, eager voice"),
 "permonik": ("Rasalgethi", "a jolly little old miner dwarf with a thick beard. Hearty, slightly croaky older male voice"),
 "snehulak": ("Umbriel", "a polite, embarrassed snowman. Soft, good-natured male voice with a slight cold"),
 "jezek": ("Iapetus", "a small snuffling hedgehog. Shy, good-hearted, slightly breathy male voice"),
 "princezna": ("Achernar", "a young, delicate, noble ice princess. Quiet, tender female voice"),
 "vodnik": ("Algenib", "an old grumpy water goblin. Deep, gurgling male voice, mysterious"),
 "drak": ("Fenrir", "a huge dragon who is actually terrified. Deep, booming but frightened male voice"),
 "rak": ("Autonoe", "a tiny little crab, relieved and shy. Small, high, thin voice"),
 "medved": ("Alnilam", "a big sleepy bear. Very deep, slow, grumbling male voice, first eager, then full and sleepy"),
 "kral_led": ("Enceladus", "a frozen ice king. Cold, tired, whispery deep male voice, sorrowful"),
 "pernicek": ("Callirrhoe", "a small gingerbread boy, about six years old. Light, cheerful, childlike voice. He speaks pure standard Czech from Prague, never Slovak"),
 "anicka": ("Aoede", "Anička, a dreamy eight-year-old girl. High, gentle child voice"), "kubik": ("Laomedeia", "Kubík, a five-year-old little boy. High child voice, earnest"), "lucinka": ("Kore", "Lucinka, a confident ten-year-old girl. Brave girl's voice")}
DETI = [[(j, [f"{k}_{j}" for k in ("pomoc", "d1", "d2", "d3")]) for j in ("anicka", "lucinka")], [("kubik", [f"{k}_kubik" for k in ("pomoc", "d1", "d2", "d3")]), ("vodnik", ["brcal_1", "brcal_2"])]]; PRIDANE = [[("jiskra", ["brat_1", "brat_plno", "pijak_1", "u41_prem", "u52_prem"])], [("vypravec", ["prem_1"])], [("vypravec", ["kap_1", "kap_2", "kap_3", "kap_4"])], [("kankal", ["kap_4b"])], [("jiskra", ["bk_1", "bk_2", "bv_1", "bv_2"])], [("jiskra", ["bd_1", "bd_2", "br_1", "br_2", "vez_1"])], [("kankal", ["bn_1"])], [("vypravec", ["bn_2"])], [("jiskra", ["skrab_1", "skrab_2"])], [("jiskra", ["skluz_1"])], [("jiskra", ["dok_co", "dok_co2", "dok_barva", "dok_tah", "dok_ne"])], [("jiskra", ["predloha", "u11_mrkev", "u11_kapsa"])], [("sova", ["sova_u12", "sova_vidi"])], [("zajic", ["zajic_5"])], [("jezibaba", ["jezibaba_3"])], [("permonik", ["permonik_2", "permonik_3"])], [("kral_led", ["ramp_5"])], [("vypravec", ["stranka_2"])], [("jiskra", ["dok_nitky", "dok_rada", "u11_kost", "u22_kola", "u22_vlak"])], [("jiskra", ["tecky_s", "u42_bedna", "u31_hora", "u32_barva", "u41_led2", "u43_prem", "u52_prem2"])], [("snehulak", ["snehulak_z"])], [("kankal", ["stranka_1"])], [("jiskra", ["u22_kola", "u22_vlak", "voda_0"])], [("jiskra", ["knp_0", "knp_k", "knp_n", "knp_p"])], [("jiskra", ["u52_hodiny", "u53_pecete", "cap_0", "cap_mix", "stop_0", "kuk_ne", "lout_2", "lout_3"])], [("jiskra", ["bab_0", "skat_0", "opic_0", "opic_ty", "opic_ne", "opic_2", "kou_0"])], [("zaba", ["zaba_u23", "zaba_u23b", "voda_1", "voda_2", "voda_3", "voda_4"])], [("permonik", ["permonik_u33", "permonik_u33b", "knp_2", "knp_ano", "knp_posl", "knp_ne", "knp_st"])], [("sova", ["sova_u51", "sova_ano2", "cap_r", "cap_b", "cap_y", "cap_g", "cap_o", "cap_p", "cap_ne"])], [("pernicek", ["bab_1", "bab_kde", "bab_mam", "bab_fuj", "bab_2"])], [("mysak", ["skat_1", "skat_ted", "skat_ano", "skat_ne", "skat_2"])], [("princezna", ["princezna_2", "kou_led"])], [("vypravec", ["lout_1"])], [("jiskra", ["klub_0", "klub_ne", "brus_0", "brus_ano", "hon_0", "hon_ne"])], [("jiskra", ["u21_obruc", "pras_0", "pras_1", "pras_ano", "zab_0", "zab_ne"])]]; HOTOVE = {i for d in DETI + PRIDANE for _, L in d for i in L}      # vlastní dávky
OPRAVY = [[("jiskra", ["u53_pecete"]), ("jezibaba", ["st_u13", "volni_2"])], [("zaba", ["st_u21", "had_tecka"])]]      # model je vynechal nebo změnil
# Postavy, jejichž věty dřív vznikly různými modely a v jedné scéně měnily hlas: všechny jejich věty jednou dávkou. Poslední dávka platí, starší střih přepíše.
JEDNIM = "zaba jezibaba mysak permonik sova pernicek princezna kankal".split()
NOVE = [[("jiskra", ["vlak_skok", "obrys_3", "paleta_2", "u21_zaba", "pras_1", "skluz_1", "u42_bedna", "u42_bedna2"])]]
# Zlatá slova, průvodci, překlepy, velryba a úpravy příběhu. Postavy z JEDNIM je mají ve své celé dávce, jen žába dostane jedinou novou větu zvlášť.
VLNA = [[("vypravec", "zaver_2 zaver_3 s53_3 bn_2 zl_u43 taj_ryma taj_konev ve_0 ve_4 sk42_3 noc_v pod_v bo_1 ji_6".split())],
 [("jiskra", "predloha zl_0 zl_u11 zl_u12 zl_u13 zl_u21 zl_u22 zl_u23 zl_u31 zl_u32 zl_u33 zl_u41 zl_u42 zl_u51 zl_u52 zl_u53 ve_1 ve_2 ve_3 ve_5 ve_6".split())],
 [("jiskra", "u53_boss s53_13 hrave_1 taj_tost taj_vosa taj_zora taj_let taj_sad taj_mouka taj_loutka taj_soda taj_moda taj_kava taj_hlava taj_slava taj_krab sk42_4 pod_jiskra ji_5".split())],
 [("anicka", [f"{k}_anicka" for k in ("pomoc", "d1", "d2", "d3", "pod")]), ("lucinka", [f"{k}_lucinka" for k in ("pomoc", "d1", "d2", "d3", "pod")])],
 [("kubik", [f"{k}_kubik" for k in ("pomoc", "d1", "d2", "d3", "pod")]), ("zajic", ["st_u11", "jde_zajic"])],
 [("snehulak", ["st_u41", "jde_snehulak"]), ("jezek", ["st_u42", "jde_jezek"])], [("jiskra", "kalamar kalamar_2 u11_barvy u32_oblacek oblacek_2 umi_p umi_g umi_o".split())],
 [("jiskra", "poupe_1 poupe_2 kramek_1 studna_1 studna_2 studna_3".split())],      # kaňky jako kamarádi, krámek, studánka
 [("jiskra", "zatoulal pri_1 pri_2 u12_rozcesti u12_kus1 u12_kus2 u12_kus3 u12_dvere stopa_1 tajne_1".split())],
 [("jiskra", ["umi_o"])],      # víc hráčů, rozcestí v 1-2
 [("jiskra", "les_nora misto_nikdo".split())], [("zajic", ["les_zajic"])], [("pernicek", ["bab_2", "pomoc_pernicek"])],      # les osmi pastelek
 [("pernicek", "host_1 host_2 host_3 host_4 host_5 host_6 host_7 host_8 host_9 host_10 host_11 host_12 host_13 z11_1 z11_3 z12_2".split())],
 [("jiskra", "oslava_1 oslava_2 party_2 les_vys les_rada navod_nos navod_drep navod_barva u12_nitka u12_voda".split()), ("jezibaba", "jezibaba_1 jezibaba_3 jezibaba_5 jezibaba_6 party_1 party_3".split())], [("zajic", ["zajic_6", "zajic_napred"]), ("vypravec", ["party_4", "z12_1", "s13_2", "s33_4", "t51_1", "t52_1"])],
 [("jiskra", "z11_2 z12_3 studna_1 studna_3 studna_4".split())],
 [("jiskra", "u21_lekniny t21_1 t21_2 t21_3 t21_4 t22_1 s22_5 t23_1 t23_4".split())], [("vodnik", "s22_1 s22_2 s22_3 s22_4 t23_2 t23_3".split())], [("zaba", ["t21_5"]), ("mysak", ["mysak_1"])],
 [("jiskra", "t31_1 t31_2 s32_1 s32_2 s33_2".split())], [("permonik", ["t31_3", "t31_4"]), ("rak", ["s33_1", "s33_3"])],
 # krále a princeznu zvlášť: ve společné krátké dávce přečetla obě věty princezna
 [("jiskra", "t41_1 t42_1 t42_2 t43_1".split())], [("medved", ["t41_2", "t41_3"]), ("snehulak", ["t42_3", "t42_4"])], [("kral_led", ["t43_2"])], [("princezna", ["t43_3"])],
 [("jiskra", "u51_knihy t51_2 t51_kdo t51_3 t52_2 t52_3".split())],
 [("vypravec", ["t21_0"])],
 # Postavy, které po dávkách s pár větami měnily hlas (zajíc měl tři): celá postava vždy jednou dávkou. Novou větu proto nenamlouvat samotnou, ale přidat ji sem a namluvit postavu znovu celou.
 [("zajic", "zajic_1 zajic_2 zajic_3 zajic_4 zajic_5 zajic_6 st_u11 jde_zajic zajic_napred les_zajic".split())],
 [("snehulak", "snehulak_1 snehulak_2 snehulak_3 snehulak_z st_u41 jde_snehulak t42_3 t42_4".split())],
 [("kral_led", "ramp_1 ramp_2 ramp_5 t43_2".split())],
 [("rak", "skvarek_3 skvarek_4 st_u33 s33_1 s33_3".split())],
 [("pernicek", "host_1 host_2 host_3 host_4 z11_1 z11_3 host_5 host_6 host_7 host_8 host_11 host_12 z12_2 host_9 host_10 bab_1 bab_kde bab_mam bab_fuj bab_2 host_13 pomoc_pernicek d1_pernicek d2_pernicek d3_pernicek".split())],      # hlas Zephyr měl v 1-3 slovenský přízvuk
 [("jezibaba", "jezibaba_1 jezibaba_5 jezibaba_2 s13_1 s13_3 jezibaba_3 jezibaba_6 st_u13 volni_2 party_1 party_3".split())],
 [("medved", "u41_med u41_med2 t41_2 t41_3".split())],
 [("vodnik", "brcal_1 brcal_2 s22_1 s22_2 s22_3 s22_4 t23_2 t23_3 st_u23".split())],
 [("princezna", "princezna_1 princezna_2 princezna_3 kou_led st_u43 jde_princezna t43_3".split())],
 [("sova", "sova_u12 sova_ano sova_u51 sova_ano2 had_nitka st_u12 st_u51 sova_vidi cap_r cap_b cap_y cap_g cap_o cap_p cap_ne jde_sova".split())],
 [("jiskra", ["t21_2", "kalamar"])],
 # 2. 1. 2027: z nových dávek sovy a žáby se vzaly jen sova_ano2 a zaba_3, ostatní věty mají starší, vyrovnanější střih (a časy barev v capicka.gd SLOVO platí pro něj)
 [("zaba", "zaba_3 zaba_u23 zaba_u23b t21_5 st_u21 had_tecka voda_1 voda_2 voda_3 voda_4".split())],
 [("vypravec", ["svet_2"])]]      # cesta na oslavu, druhý svět: ztracené hlasy
DOTOCENE = {"lo_1", "lo_2", "ji_3"}      # přibyly později, vlastní dávka, aby se neposílalo znovu všechno
def davky():
    v = {k: [i for i, h in H.items() if h["kdo"] == k and i not in HOTOVE] for k in P}; pozd = [i for i in v["vypravec"] if i in DOTOCENE]; v["vypravec"] = [i for i in v["vypravec"] if i not in DOTOCENE]; D = [[("vypravec", pozd)]]
    for k, n in (("vypravec", 2), ("jiskra", 4)): L = v[k]; q = -(-len(L)//n); D += [[(k, L[i:i+q])] for i in range(0, len(L), q)]
    D += [[(k, v[k])] for k in "kankal jezibaba zaba mysak".split()]
    return D + [[(a, v[a]), (b, v[b])] for a, b in (("sova", "zajic"), ("permonik", "princezna"), ("snehulak", "jezek"), ("medved", "kral_led"), ("drak", "rak"), ("vodnik", "pernicek"))] + DETI + OPRAVY + PRIDANE + [[(k, [i for i, h in H.items() if h["kdo"] == k and i != "jde_zaba"])] for k in JEDNIM] + NOVE + VLNA
def otisk(d): return hashlib.sha1(json.dumps([(P[k][0], [H[i]["text"] for i in L]) for k, L in d]).encode()).hexdigest()[:10]
def ucet(t=None):
    f = f"{TMP}/ucet.json"; d = json.load(open(f)) if os.path.exists(f) else []
    if t: d.append(t); json.dump(d, open(f, "w"))
    return sum(x[1] for x in d)*CENA
KRATCE = "--kratce" in sys.argv
def zadost(d, model):
    dva = len(d) > 1; T = "\n\n".join((f"{k}: " if dva else "") + H[i]["text"] for k, L in d for i in L)
    prof = "\n".join(f"{k + ' – ' if dva else 'Character in a Czech fairy-tale game for children: '}{P[k][1]}." for k, _ in d)
    txt = f"# AUDIO PROFILE\n{prof}\n\n# DIRECTOR'S NOTES\nNative Czech speaker from Prague, standard Czech pronunciation (not Slovak), natural lively Czech intonation, every line acted with the emotion of its text. Fluent phrasing, no odd pauses inside sentences. The lines are separate game cues: leave a clear pause of about one second between paragraphs. Speak only the transcript, exactly once.\n\n# TRANSCRIPT\n{T}"
    h = lambda k: {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": P[k][0]}}}
    sc = {"multiSpeakerVoiceConfig": {"speakerVoiceConfigs": [{"speaker": k, **h(k)} for k, _ in d]}} if dva else h(d[0][0])
    casti = [{"text": txt}]
    if KRATCE: txt = f"Say in standard Czech{', lively fairy-tale dialogue' if dva else ', ' + P[d[0][0]][1].split('. ', 1)[-1]}:\n\n{T}"; casti = [{"text": txt}]      # krátká dávka: dlouhé pokyny by model přečetl nahlas
    if dva: hl = txt[:len(txt) - len(T)]; casti = [{"text": (hl if j == 0 else "") + H[i]["text"], "speechMetadata": {"speaker": k}} for j, (k, i) in enumerate((k, i) for k, L in d for i in L)]
    b = {"contents": [{"role": "user", "parts": casti}], "generationConfig": {"responseModalities": ["AUDIO"], "maxOutputTokens": int(1500 + len(T)/6*25), "speechConfig": {"languageCode": "cs-CZ", **sc}}}
    r = urllib.request.Request(f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent", json.dumps(b).encode(), {"Content-Type": "application/json", "x-goog-api-key": os.environ.get("GEMINI_API_KEY", "dummy")})
    return json.load(urllib.request.urlopen(r, timeout=600))
def namluv(cisla, model):
    D = davky()
    for n in cisla:
        d = D[n-1]; f = f"{TMP}/{otisk(d)}"
        if os.path.exists(f + ".wav"): print(n, "už je"); continue
        if ucet() > STROP: print("strop útraty"); return
        try: o = zadost(d, model)
        except urllib.error.HTTPError as e: print(n, model, e.code, re.sub(r"\s+", " ", e.read().decode())[:900]); return
        except Exception as e: print(n, model, repr(e)[:200]); return
        t = o.get("usageMetadata", {}).get("candidatesTokenCount", 0)
        try: c = o["candidates"][0]; a = b"".join(base64.b64decode(q["inlineData"]["data"]) for q in c["content"]["parts"] if "inlineData" in q)
        except Exception: ucet([n, t]); print(n, "bez zvuku", str(o)[:300]); continue
        if a[:4] == b"RIFF": open(f + ".wav", "wb").write(a)
        else:
            import wave
            with wave.open(f + ".wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(24000); w.writeframes(a)
        json.dump({"davka": d, "model": model, "konec": c.get("finishReason")}, open(f + ".json", "w")); print(n, model, len(a)//48000, "s", c.get("finishReason"), "celkem $%.3f" % ucet([n, t]), flush=True)
holy = lambda s: re.sub(r"[^a-z0-9]", "", unicodedata.normalize("NFD", s.lower()).encode("ascii", "ignore").decode())
def slova(f):
    """Rozpoznaná slova s časy, výsledek se uloží vedle nahrávky."""
    if os.path.exists(f + ".slova"): return json.load(open(f + ".slova"))
    from faster_whisper import WhisperModel; m = WhisperModel(os.path.dirname(TMP) + "/tts/whisper", device="cpu", compute_type="int8", cpu_threads=int(os.environ.get("VLAKEN", "2")))
    import librosa, numpy as np; from faster_whisper import WhisperModel; m = WhisperModel(os.path.dirname(TMP) + "/tts/whisper", device="cpu", compute_type="int8", cpu_threads=int(os.environ.get("VLAKEN", "2")))
    y, _ = librosa.load(f + ".wav", sr=16000); e = np.sqrt(np.convolve(y*y, np.ones(320)/320, "same"))[::160]; w = []; a = 0      # úseky do 24 s, řez v nejdelším tichu; v celku rozpoznávač po anglických pokynech vynechává
    while a < len(e) - 20:
        b = len(e)
        if b - a > 2400:
            q = e[a+1200:a+2400] < .006; nej = (0, 1200); k = 0
            while k < len(q):
                n = k
                while n < len(q) and q[n]: n += 1
                if n - k > nej[0]: nej = (n - k, (n + k)//2)
                k = max(n, k + 1)
            b = a + 1200 + nej[1]
        s, _ = m.transcribe(np.pad(y[a*160:b*160], (0, 8000)), language="cs", word_timestamps=True, beam_size=1, condition_on_previous_text=False, vad_filter=False); w += [(q.word.strip(), float(q.start) + a/100, float(q.end) + a/100) for z in s for q in z.words]; a = b
    json.dump(w, open(f + ".slova", "w")); return w
def zkrat(y, SR, nej=.65):
    """Tiché úseky uvnitř věty delší než nej (s) zkrátí na tuto délku."""
    import numpy as np; e = np.sqrt(np.convolve(y*y, np.ones(882)/882, "same")); t = e < max(e.max()*.012, .003); d = np.flatnonzero(np.diff(np.concatenate([[0], t.astype(int), [0]]))); v = []; p = 0; x = int(.02*SR); r = np.linspace(0, 1, x)
    for a, b in zip(d[::2], d[1::2]):
        if a == 0 or b >= len(y) - 1 or b - a <= nej*SR: continue
        a, b = a + int(nej*SR/2), b - int(nej*SR/2); q = y[p:a + x].copy(); q[-x:] = q[-x:]*(1 - r) + y[b - x:b]*r if b - x >= a else q[-x:]; v.append(q); p = b
    return np.concatenate(v + [y[p:]])
def zacatek(y, SR):
    """Odřízne nádech a šum před první hlasitou slabikou, nechá 70 ms."""
    import numpy as np; w = int(.03*SR); e = np.sqrt(np.convolve(y*y, np.ones(w)/w, "same")); return y[max(0, int(np.argmax(e > e.max()*10**(-26/20))) - int(.07*SR)):]
def evidence(ids):
    """Záznam pro kontrola.py, ať hlídá chybějící a zastaralé věty."""
    import soundfile as sf; from postavy import otisk as o; C = f"{AUDIO}/hlasy/_hash.json"; O = {k: v for k, v in json.load(open(C)).items() if k in H} if os.path.exists(C) else {}
    for i in [q for q in ids if os.path.exists(f"{AUDIO}/hlasy/{q}.ogg")]: q = sf.info(f"{AUDIO}/hlasy/{i}.ogg"); O[i] = {"hash": o(H[i]["kdo"], H[i]["text"], i), "delka": round(q.frames/q.samplerate, 2), "cer": 0.0, "zdroj": "gemini"}
    json.dump(O, open(C, "w"), ensure_ascii=False, indent=0, sort_keys=True)
def strihej(cisla, zapis=True):
    import numpy as np, librosa; from dsp import SR, hlasitost, okraje, orez, uloz
    D = davky(); spatne = []
    for n in cisla:
        d = D[n-1]; f = f"{TMP}/{otisk(d)}"
        if not os.path.exists(f + ".wav"): continue
        x, _ = librosa.load(f + ".wav", sr=SR); w = slova(f); do = next((float(q[5:]) for q in sys.argv if q.startswith("--do=")), 0.); x = x[:int(do*SR)] if do else x; w = [q for q in w if not do or q[1] < do]; od = next((float(q[5:]) for q in sys.argv if q.startswith("--od=")), 0.); x = x[int(od*SR):]; w = [[q[0], q[1]-od, q[2]-od, *q[3:]] for q in w if q[1] >= od]; ids = [i for _, L in d for i in L]; e = np.sqrt(np.convolve(x*x, np.ones(882)/882, "same"))[::220] + 1e-6; dt = 220/SR
        A = "".join(holy(H[i]["text"]) for i in ids); B = "".join(holy(q[0]) for q in w); kde = [k for k, q in enumerate(w) for _ in holy(q[0])]; mapa = {}
        for a, b, l in difflib.SequenceMatcher(None, A, B, autojunk=False).get_matching_blocks(): mapa.update({a + j: kde[b + j] for j in range(l)})
        # hranice mezi větami: nejdelší ticho mezi posledním slovem jedné a prvním slovem druhé
        def ticho(a, b):
            q = e[int(max(0, a)/dt):int(max(b, .1)/dt)]; t = q < max(q.min()*2.2, .004); nej = (0, int(np.argmin(q))); k = 0
            while k < len(t):
                m = k
                while m < len(t) and t[m]: m += 1
                if m - k > nej[0]: nej = (m - k, (m + k)//2)
                k = max(m, k + 1)
            return max(0, a) + nej[1]*dt
        z = next((w[mapa[j]][1] for j in range(12) if j in mapa), 0.); meze = [ticho(z - 1.3, z + .2) if z > .8 else 0.]; p = 0      # před první větou bývají přečtené pokyny
        for i in ids[:-1]:
            p += len(holy(H[i]["text"])); l = next((mapa[j] for j in range(p-1, max(p-14, -1), -1) if j in mapa), None); r = next((mapa[j] for j in range(p, min(p+14, len(A))) if j in mapa), None)
            if l is None or r is None: meze.append(None); continue
            a, b = w[l][2] - .35, w[r][1] + .35; meze.append(ticho(min(a, b - .2), b))
        z = next((w[mapa[j]][2] for j in range(len(A)-1, len(A)-12, -1) if j in mapa), len(x)/SR); meze.append(ticho(z - .1, z + 1.2) if len(x)/SR - z > 1.3 else len(x)/SR); p = 0      # za poslední větou občas přidá vlastní
        for j, i in enumerate(ids):
            t = holy(H[i]["text"]); shoda = sum((p + k) in mapa for k in range(len(t)))/len(t); p += len(t)
            if meze[j] is None or meze[j+1] is None or meze[j+1] - meze[j] < .3: spatne.append(i); print(n, i, "nenalezeno"); continue
            y = orez(x[int(meze[j]*SR):int(meze[j+1]*SR)].astype(float), -44, .03); y = zkrat(zacatek(y, SR), SR); T = len(y)/SR; rych = len(t)/T
            if shoda < .8 or not 5 < rych < 21: spatne.append(i); print(n, i, "shoda %.2f, %.1f s, %.0f písmen/s" % (shoda, T, rych), H[i]["text"][:60])
            if zapis and shoda >= .55: uloz(hlasitost(okraje(np.pad(y - y.mean(), (0, int(.06*SR))), .008, .05), -18, -1.5), f"hlasy/{i}.ogg", 4)
    print("ke kontrole:", *spatne)
if __name__ == "__main__":
    a = [q for q in sys.argv[2:] if not q.startswith("--")]; D = davky(); c = [int(q) for q in a] or list(range(1, len(D) + 1)); model = next((q[8:] for q in sys.argv if q.startswith("--model=")), "gemini-3.8-flash-tts"); k = (sys.argv[1:] or ["davky"])[0]
    if k == "davky": [print(j + 1, otisk(d), "hotovo" if os.path.exists(f"{TMP}/{otisk(d)}.wav") else "chybí", *(f"{q}:{len(L)} vět, {sum(len(H[i]['text']) for i in L)} znaků" for q, L in d)) for j, d in enumerate(D)]
    elif k == "namluv": namluv(c, model)
    elif k == "strihej": strihej(c)
    elif k == "evidence": evidence(list(H))
