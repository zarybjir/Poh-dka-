"""Hudba z modelu Lyria. Použití: music_gen.py [klíč ...]"""
import sys
from gemini import call
COMMON = (" Instrumental only, absolutely no vocals, no choir words, no speech, no sound effects. "
          "Polished modern film-score production, real orchestra sound, wide stereo, clean mix, no distortion. ")
LOOP = ("Steady constant tempo and constant key for the whole piece. Establish the full texture quickly within the first "
        "few bars, keep an even intensity suitable as a looping video game soundtrack, avoid a big final cadence. ")
T = {
 "menu": "A 2 minute 30 second calm, majestic orchestral piece in D major, 72 BPM: warm string pads, solo French horn melody, soft piano, harp, distant woodwinds. Mood: dawn over high mountains, quiet awe and freedom." + COMMON + LOOP,
 "flight_alps": "A 2 minute 45 second uplifting adventurous orchestral piece in G major, 112 BPM: flowing string ostinato, soaring violins, noble French horns, light percussion, flutes and glockenspiel sparkle. Mood: joyful flying over sunlit alpine peaks." + COMMON + LOOP,
 "flight_winter": "A 2 minute 45 second cool airy cinematic piece in B minor, 90 BPM: glassy bowed textures, celesta, high string harmonics, soft pulsing low strings, sparse piano, subtle deep percussion, light underlying tension. Mood: flying alone over glaciers in crisp winter air." + COMMON + LOOP,
 "flight_fjord": "A 2 minute 45 second wide nordic cinematic piece in E minor, 84 BPM: hardanger-style fiddle, nyckelharpa, warm low strings, frame drum, soft horns, spacious reverb. Mood: evening light over deep fjords, melancholic yet hopeful." + COMMON + LOOP,
 "race": "A 2 minute 30 second driving energetic hybrid orchestral piece in A minor, 140 BPM: fast staccato strings, punchy taiko and electronic drums, pulsing synth bass, bold brass stabs. Mood: high-speed air race, exciting and positive." + COMMON + LOOP,
 "combat_1": "A 2 minute 30 second tense action orchestral piece in D minor, 132 BPM: relentless low string ostinato, snare and taiko percussion, aggressive brass, tremolo violins. Mood: aerial dogfight, danger and focus." + COMMON + LOOP,
 "combat_2": "A 2 minute 30 second fast hybrid action piece in C minor, 150 BPM: spiccato strings, distorted synth bass pulse, heavy hybrid drums, rising brass figures, urgent staccato horns. Mood: desperate pursuit, outnumbered pilots." + COMMON + LOOP,
 "boss": "A 2 minute 45 second massive epic orchestral piece in F minor, 100 BPM: huge low brass, pounding war drums, deep contrabass ostinato, wordless dark texture from low strings and organ, anvil hits, menacing main motif. Mood: a gigantic armoured airship looming above the clouds." + COMMON + LOOP,
 "victory": "A short 18 second triumphant orchestral fanfare in G major, 112 BPM: brass melody, timpani roll, soaring strings, cymbal swell, ending on one bright final chord that rings out. The whole piece is only 18 seconds long." + COMMON,
 "defeat": "A short 10 second sombre orchestral cue in D minor, slow: solo cello and low strings descending phrase, soft timpani, fading out quietly. The whole piece is only 10 seconds long." + COMMON,
}
MODEL = {"victory": "lyria-4", "defeat": "lyria-3-clip-preview"}
for k in sys.argv[1:] or T:
    p, t = call(MODEL.get(k, "lyria-4"), {"contents": [{"parts": [{"text": T[k]}]}]}, "mus_" + k, "music")
    print(k, p, t[:300].replace("\n", " | "))
