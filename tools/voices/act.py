"""Voice sample 2. Bark (MIT) invents the speakers (references.py), Chatterbox Turbo (MIT) acts, Whisper picks the clearest of three takes.
Usage: act.py WORK_DIR [PERSON ... | join]   WORK_DIR/ref holds the speakers. No real person is imitated."""
import sys, os, re, difflib, subprocess, numpy as np, soundfile as sf, librosa, torch
torch.set_num_threads(2)
D = sys.argv[1] + '/'
# person: speaker, pitch of the speaker, effect on the result, line
WHO = {
 'tony': ('m6', .90, '', "You in, or are you out? [sigh] Take your time. I've got two fingers and all night."),
 'barry': ('m1', 1.0, '', "Oh, hello! Don't get up. [chuckle] I can't. I've stuck to the chair."),
 'elbows': ('f9', .80, 'shake', "Come here, dear, give us a hug. [cough] Mind the elbows. No, the other ones. No. The other ones."),
 'desmond': ('m1', 1.14, '', "[laugh] He asked what's in the soup! [laugh] And I said, [laugh] where's your brother?"),
 'nigel': ('m3', 1.08, 'high', "[gasp] A customer! Oh no. Hello. It's all stolen. [groan] Why did I say that? I always say that!"),
 'mikel': ('m8', .94, 'low', "Tell him I'm not talking to him."),
 'miker': ('m7', 1.06, '', "Tell him he just did."),
 'pim': ('m4', .76, 'bath', "[sigh] Occupied. Still occupied. It's been eleven years, love. [chuckle] Use the sink."),
 'whole': ('m0', .72, 'low', "Good evening. Please, do run. [sigh] I'll wait here. You'll drop something."),
 'gary': ('m7', .74, '', "Hi. I'm Gary. Ten fingers. Ten toes. [sniff] People cross the road."),
}


def ffmpeg(a, b, f):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', a, '-af', f, '-ar', '24000', b], check=True)


def shake(a, sr):      # an old throat: pitch and loudness both tremble
    t = np.arange(len(a)) / sr
    w = np.sin(2 * np.pi * 5.1 * t + .8 * np.sin(2 * np.pi * .9 * t))
    return (np.interp(t + .0011 * w, t, a) * (1 + .16 * w)).astype('f4')


def words(t):
    t = re.sub(r'\[.*?\]', ' ', t).lower().replace('10', 'ten').replace('11', 'eleven')
    return [w for w in re.sub(r"[^a-z' ]", ' ', t).split() if not re.fullmatch(r'(ha|he|hee|huh|uh|um|oh|ah|hm)+', w)]      # a sigh is no mistake


def join():
    """All lines after each other, plus the timing that film.gd needs."""
    import json
    names = {k: v['name'] for k, v in json.load(open('data/people.json')).items()}
    sr, t, out, cues = 24000, .5, [np.zeros(12000, 'f4')], []
    for k, (_, _, _, line) in WHO.items():
        if not os.path.exists(D + k + '.wav'):
            continue
        b, _ = sf.read(D + k + '.wav', dtype='f4')
        d, gap, who = len(b) / sr, .25 if k == 'mikel' else .8, 'mikes' if k.startswith('mike') else k
        loud = [float(np.sqrt((b[j:j + 800] ** 2).mean())) for j in range(0, len(b), 800)]
        cues.append(dict(who=k, name=names[who], text=' '.join(re.sub(r'\[.*?\]', '', line).split()), start=t, end=t + d, gap=gap, loud=loud))
        out += [b, np.zeros(int(gap * sr), 'f4')]
        t += d + gap
    sf.write(D + 'sample.wav', np.concatenate(out), sr)
    json.dump(dict(length=t, cues=cues), open(D + 'cues.json', 'w'))
    print('joined', len(cues), 'lines,', round(t, 1), 's')


if __name__ == '__main__':
    if sys.argv[2:] == ['join']:
        join()
        sys.exit()
    from chatterbox.tts_turbo import ChatterboxTurboTTS
    from transformers import pipeline
    home = [r for r, _, f in os.walk(os.environ['HF_HOME']) if 't3_turbo_v1.safetensors' in f][0]
    act = ChatterboxTurboTTS.from_local(home, 'cpu')
    hear = pipeline('automatic-speech-recognition', 'openai/whisper-base.en')
    LOW = 'rubberband=pitch=0.82:formant=preserved,'             # the actor ignores how low its speaker is
    for k in sys.argv[2:] or WHO:
        ref, pitch, fx, line = WHO[k]
        ffmpeg(D + f'ref/{ref}.wav', D + k + '_ref.wav', f'agate=threshold=0.02:ratio=9,rubberband=pitch={pitch},loudnorm=I=-27:TP=-2,apad=pad_dur=0.5')
        act.prepare_conditionals(D + k + '_ref.wav', norm_loudness=False)      # its own version turns the sound into doubles and crashes
        best = (-1,)
        for take in range(3):
            torch.manual_seed(take + 11)
            a = act.generate(line, temperature=.85).squeeze(0).numpy()
            a, _ = librosa.effects.trim(a, top_db=38)
            got = hear({'raw': librosa.resample(a, orig_sr=act.sr, target_sr=16000), 'sampling_rate': 16000})['text']
            score = difflib.SequenceMatcher(None, words(line), words(got)).ratio()
            print(f'  {k} {take} {score:.2f} {len(a) / act.sr:.1f}s {got}', flush=True)
            if score > best[0] + .03:
                best = (score, a)
        a = shake(best[1], act.sr) if fx == 'shake' else best[1]
        sf.write(D + k + '_raw.wav', a, act.sr)
        ffmpeg(D + k + '_raw.wav', D + k + '.wav', ('aecho=0.8:0.6:45|80|130:0.3|0.2|0.12,' if fx == 'bath' else 'agate=threshold=0.01:ratio=9,') + {'low': LOW, 'high': LOW.replace('0.82', '1.14')}.get(fx, '') + 'loudnorm=I=-17:TP=-2')
        loud = librosa.feature.rms(y=a, frame_length=2048, hop_length=512)[0]
        f0 = librosa.pyin(a, fmin=60, fmax=400, sr=act.sr)[0]
        f0 = f0[loud[:len(f0)] > loud.max() * .1]                 # the speakers hum a little in their pauses
        print(f'{k}: heard {best[0]:.2f}, {len(a) / act.sr:.1f}s, pitch {np.nanmedian(f0):.0f} Hz', flush=True)
    print('DONE')
