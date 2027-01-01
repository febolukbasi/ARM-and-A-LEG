"""Gives everybody in the game a voice: assets/voices/WHO_HASH.ogg for each line of script.py.
Bark (MIT) invents the speakers (references.py), Chatterbox Turbo (MIT) acts, Whisper checks the words. No real person is imitated.
Usage: record.py WORK_DIR [SPEAKER ...]      can be stopped and started again; changed lines get a new name and are recorded again"""
import collections, hashlib, os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from script import script

OUT = 'assets/voices/'
# speaker: reference, pitch of the reference, pitch of the result, effect, a sound they make, how often
CAST = {
 'tony': ('m6', .90, 1, '', 'sigh', .2), 'barry': ('m1', 1, 1, '', 'chuckle', .3), 'elbows': ('f9', .80, 1, 'shake', 'cough', .2),
 'desmond': ('m1', 1.14, 1.04, '', 'laugh', .6), 'nigel': ('m3', 1.08, 1.14, '', 'gasp', .45), 'mikel': ('m8', .94, .84, '', '', 0),
 'miker': ('m7', 1.06, 1.05, '', '', 0), 'pim': ('m4', .76, .95, 'bath', 'sigh', .3), 'whole': ('m0', .72, .82, '', '', 0),
 'gary': ('m7', .74, 1, '', 'sniff', .1), 'lenny': ('m_ru', .9, .88, '', 'sniff', .25), 'dave': ('m3', .9, 1, '', 'clear throat', .2),
 'ferris': ('m_es', .95, .96, '', 'sigh', .4), 'rosa': ('f_it', 1, 1, '', '', 0), 'pawl': ('m_ru', .8, .82, '', 'cough', .2),
 'tibia': ('m_de', .95, .93, '', '', 0), 'constable': ('m8', 1, 1.05, '', '', 0), 'moira': ('f_it', 1.06, 1.08, '', 'chuckle', .2),
 'collector': ('m_ru', 1, .94, '', '', 0), 'roland': ('m0', .95, .96, 'hall', 'sigh', .2), 'critic': ('m_fr', .9, .92, '', 'sniff', .3),
 'judge': ('m0', .8, .88, 'shake', 'clear throat', .3), 'crumb': ('m4', 1, 1.03, '', '', 0), 'patella': ('m4', .8, .9, 'hall', '', 0),
 'hogg': ('m6', .8, .82, '', 'chuckle', .25), 'docker': ('m4', .9, .9, '', 'cough', .2), 'denise': ('f_pl', 1, 1.04, '', 'chuckle', .2),
 'vince': ('m6', 1, .94, '', '', 0), 'palm': ('m_pt', 1, 1.06, '', '', 0), 'phil': ('m8', 1.05, 1.03, '', '', 0),
 'oops': ('m_de', 1.05, 1.08, '', 'gasp', .2), 'linda': ('f_pl2', 1.02, 1, '', 'laugh', .1), 'oliver': ('m_es', 1.05, 1.06, '', 'chuckle', .2),
 'mrh': ('m8', .85, .92, '', 'groan', .2), 'mrsh': ('f_de', .95, .96, '', '', 0), 'collective': ('m_it', .85, .8, 'crowd', '', 0),
 'ruth': ('f9', .92, 1.04, '', '', 0), 'clive': ('m1', .9, .95, '', 'gasp', .2), 'fandango': ('m_it', 1, 1.02, 'hall', '', 0),
 'loaf': ('m6', .95, .88, '', 'sigh', .2), 'sedge': ('f_pl2', .88, .94, '', 'sniff', .4), 'pinch': ('m_pt', 1.08, 1.12, '', 'sniff', .1),
 'nick': ('m_pt', .98, 1.0, '', 'sniff', .1), 'shanks': ('m_es', .85, .84, '', 'cough', .1), 'vesper': ('f_fr', 1, .97, '', 'sigh', .2),
 'stamp': ('f_de', 1.02, 1.03, '', 'sigh', .25), 'dolores': ('f_it2', .88, .9, 'hall', 'gasp', .4), 'moss': ('m_pt', .85, .9, '', 'chuckle', .25),
 'plenty': ('f_fr', 1.08, 1.08, '', 'laugh', .15), 'kev': ('m7', 1.15, 1.16, '', 'sniff', .25), 'brimble': ('m0', 1.05, 1.06, '', 'chuckle', .15),
 'suds': ('f_ru', .9, .92, '', 'chuckle', .2), 'filament': ('m4', 1.1, 1.1, '', '', 0), 'moi': ('m_fr', 1, 1, '', 'sigh', .15),
 'conger': ('f_it', .88, .88, '', 'laugh', .15), 'odds': ('m_de', .85, .9, '', '', 0), 'florian': ('m3', 1, 1.04, '', 'gasp', .2),
 'mayor': ('m_it', .92, .9, '', 'laugh', .2), 'sillage': ('f_fr2', 1, 1, '', 'sniff', .5), 'brother': ('m7', .8, .94, '', '', 0),
 'visage': ('m_fr', 1.1, 1.06, '', '', 0), 'femur': ('f_it2', .8, .84, '', 'chuckle', .15), 'molar': ('m_it', 1.08, 1.12, '', 'chuckle', .4),
 'ida': ('f_ru', 1, .96, '', 'sigh', .2), 'grounded': ('m0', .9, .9, '', 'sigh', .3), 'other': ('m8', .95, .97, 'double', '', 0),
 'street_old': ('f9', .88, .96, 'shake', '', 0), 'street_lady': ('f_it2', 1.02, 1.03, '', '', 0), 'street_lass': ('f_pl', 1.06, 1.08, '', '', 0),
 'street_deep': ('m_ru', .95, .9, '', '', 0), 'street_light': ('m_it', 1.05, 1.06, '', '', 0), 'thought': ('m0', 1, 1, 'hall', '', 0),
 'delphine': ('f_pl', .93, .95, '', 'sniff', .25), 'reg': ('m7', .95, .98, '', 'gasp', .3),
 'trevor': ('m3', 1.15, 1.18, '', '', 0), 'mikes': ('m8', .94, .84, '', '', 0),
}
FX = {'': 'agate=threshold=0.01:ratio=9,', 'shake': 'agate=threshold=0.01:ratio=9,', 'bath': 'aecho=0.8:0.6:45|80|130:0.3|0.2|0.12,',
      'hall': 'aecho=0.9:0.5:90|170:0.14|0.08,', 'crowd': 'asplit=3[a][b][c];[b]rubberband=pitch=0.89,adelay=35[d];[c]rubberband=pitch=1.12,adelay=60[e];[a][d][e]amix=inputs=3:weights=1 0.6 0.5,',
      'double': 'asplit[a][b];[b]rubberband=pitch=0.97,adelay=22[c];[a][c]amix=inputs=2:weights=1 0.5,'}


def acted(who, text):
    """The words as the actor gets them: laughs as laughs, no shouting in capitals (it spells those out)."""
    made, often = CAST[who][4:]
    text = {'Occupied.': "It's occupied!"}.get(text, text)
    t = re.sub(r'\b[Hh]ee( [Hh]ee)+\b[.!]*|^Hee!', ' [laugh] ', text)
    t = re.sub(r"\b(?!I')[A-Z][A-Z']+\b", lambda m: m[0].lower(), t)
    t = re.sub(r'(^|[.!?] +)([a-z])', lambda m: m[1] + m[2].upper(), t.replace('...', ', ').lstrip(', '))
    if made and '[' not in t and int(hashlib.md5(text.encode()).hexdigest()[:4], 16) / 65536 < often:
        cut = [m.end() for m in re.finditer(r'[.!?] ', t)]
        at = 0 if made in ('gasp', 'clear throat') or not cut else cut[len(cut) // 2]
        t = f'{t[:at]}[{made}] {t[at:]}'
    return ' '.join(t.split())


def shown(t):
    return re.sub(r'\[.*?\]', ' ', t)


def run(a, b, f):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', a, *(['-filter_complex', f] if ';' in f else ['-af', f]), '-ar', '24000', '-ac', '1', *(['-c:a', 'libvorbis', '-q:a', '2'] if b.endswith('ogg') else []), b], check=True)


def main(work, only):
    import difflib, librosa, numpy as np, soundfile as sf, torch, time
    from chatterbox.tts_turbo import ChatterboxTurboTTS
    from transformers import pipeline
    from act import shake, words
    from batch import sound, tokens
    os.makedirs(OUT, exist_ok=True); os.makedirs(work + '/parts', exist_ok=True)
    home = [r for r, _, f in os.walk(os.environ['HF_HOME']) if 't3_turbo_v1.safetensors' in f][0]
    act = ChatterboxTurboTTS.from_local(home, 'cpu')
    act.t3.tfmr.to(torch.bfloat16)
    hear = pipeline('automatic-speech-recognition', 'openai/whisper-base.en')
    todo = collections.defaultdict(dict)
    for file, parts in script().items():
        for i, (who, text) in enumerate(parts):
            part = f'{work}/parts/{file}_{i}.ogg'
            if not os.path.exists(part) and (not only or who in only) and os.path.exists(f'{work}/ref/{CAST[who][0]}.wav'):
                todo[who][part] = text
    for who, lines in todo.items():
        ref, pitch, shift, fx = CAST[who][:4]
        mine = f'{work}/{who}_ref.wav'
        run(f'{work}/ref/{ref}.wav', mine, f'agate=threshold=0.02:ratio=9,rubberband=pitch={pitch},loudnorm=I=-27:TP=-2,apad=pad_dur=0.5')
        act.prepare_conditionals(mine, norm_loudness=False)
        began, best = time.time(), {}
        for take in range(3):
            left = sorted((p for p in lines if best.get(p, (0,))[0] < .8), key=lambda p: len(lines[p]))
            for k in range(0, len(left), 8):
                some = left[k:k + 8]
                torch.manual_seed(take * 100 + 11)
                for p, said in zip(some, tokens(act, [acted(who, lines[p]) for p in some], .8, 900)):
                    if len(said) < 3:
                        continue
                    a = librosa.effects.trim(sound(act, said), top_db=38)[0].astype('f4')
                    got = hear({'raw': librosa.resample(a, orig_sr=act.sr, target_sr=16000), 'sampling_rate': 16000}, **({'return_timestamps': True} if len(a) > 29 * act.sr else {}))['text']
                    want = words(shown(acted(who, lines[p])))
                    score = difflib.SequenceMatcher(None, ' '.join(want), ' '.join(words(got))).ratio()
                    if len(a) / act.sr > 2.5 + .75 * len(want):      # it rambled on
                        score -= .3
                    if score > best.get(p, (-1,))[0]:
                        best[p] = (score, a, got)
        for p, (score, a, got) in best.items():
            raw = f'{work}/{who}_raw.wav'
            sf.write(raw, shake(a, act.sr) if fx == 'shake' else a, act.sr)
            run(raw, p, FX[fx] + (f'rubberband=pitch={shift}:formant=preserved,' if shift != 1 else '') + 'loudnorm=I=-17:TP=-2')
            if score < .7:
                print(f'  UNSURE {score:.2f} {os.path.basename(p)} {lines[p]!r} -> {got!r}', flush=True)
        print(f'{who}: {len(best)}/{len(lines)} lines, {sum(len(b[1]) for b in best.values()) / act.sr:.0f}s of speech in {time.time() - began:.0f}s, heard {np.mean([b[0] for b in best.values()]):.2f}', flush=True)
    join(work)


def join(work):
    """Lines with two speakers become one file."""
    s = script()
    for file, parts in s.items():
        have = [f'{work}/parts/{file}_{i}.ogg' for i in range(len(parts))]
        if not all(map(os.path.exists, have)) or os.path.exists(OUT + file + '.ogg'):
            continue
        ins = sum((['-i', h] for h in have), [])
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', *ins, '-filter_complex', ''.join(f'[{i}]apad=pad_dur=0.25[p{i}];' for i in range(len(have))) + ''.join(f'[p{i}]' for i in range(len(have))) + f'concat=n={len(have)}:v=0:a=1', '-c:a', 'libvorbis', '-q:a', '2', OUT + file + '.ogg'], check=True)
    print(sum(os.path.exists(OUT + f + '.ogg') for f in s), 'of', len(s), 'lines have a voice', flush=True)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2:])
