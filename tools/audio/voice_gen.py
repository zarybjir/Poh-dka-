"""Hlasy: více hlášek na jedno volání TTS (šetří kvótu). Rozdělení a filtr dělá voice_build.py."""
import sys
from gemini import call
from voice_lines import L
STYLE = {"V": ("Kore", "Read in Czech, calm professional female air traffic controller, neutral and clear"),
         "J": ("Orus", "Read in Czech, focused professional male fighter pilot on the radio, energetic but not theatrical")}
def batches():
    v = [x for x in L if x[1] == "V"]; j = [x for x in L if x[1] == "J"]
    ev = [x for x in v if not x[0].startswith(("vo_tut", "vo_brief"))]; tb = [x for x in v if x not in ev]
    h = len(ev) // 2 + 1; k = len(j) // 2 + 1
    return {"V1": ev[:h], "V2": ev[h:], "V3": tb[:12], "V4": tb[12:], "J1": j[:k], "J2": j[k:]}
if __name__ == "__main__":
    B = batches()
    for b in sys.argv[1:] or B:
        s = B[b][0][1]; voice, st = STYLE[s]
        # Pokyn drž krátký: dlouhé české poznámky model předčítal.
        txt = st + ", long silence after every line:\n\n" + "\n\n[long pause]\n\n".join(t for _, _, t in B[b])
        p, t = call("gemini-3.8-flash-tts", {"contents": [{"parts": [{"text": txt}]}], "generationConfig": {
            "responseModalities": ["AUDIO"], "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice}}}}}, "vo_" + b, "tts")
        print(b, len(B[b]), p, t[:200])
