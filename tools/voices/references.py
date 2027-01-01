# reference voices: Bark (MIT) invents the speakers, ffmpeg changes age and size
import sys,numpy as np,soundfile as sf,torch
torch.set_num_threads(2); D=sys.argv[1]+'/'
from transformers import AutoProcessor,BarkModel
p=AutoProcessor.from_pretrained('suno/bark-small'); m=BarkModel.from_pretrained('suno/bark-small').eval()
T={'f9':(9,"Well, I told him, dear, I've lived on this street for eighty years, and nobody has ever brought the bucket back. Not once!"),
'm3':(3,"Okay. Okay. So I think there's somebody at the door, and I really, really don't want to open it. Oh no."),
'm6':(6,"Look. I've been dealing cards since before you were born. You want to win? Hah! Everybody wants to win. Sit down."),
'm1':(1,"Oh, that's wonderful! I mean, honestly, who keeps a ladder in the kitchen? I had to sit down, I was laughing so much."),
'm7':(7,"Hello! Lovely to see you. Isn't it cold today? I don't mind it, really, you get used to it, after a while."),
'm0':(0,"Good evening. There is no hurry at all. I can wait. I have waited for most of my life, and I am quite good at it."),
'm8':(8,"No, you tell him. I'm not talking to him. I said what I said, and he knows what he did with my sandwich."),
'm4':(4,"I've been in this bathroom for eleven years. It's a good bathroom. There's a window, if you stand on the bath.")}
for k in sys.argv[2:]:
    v,t=T[k]; best=None
    for seed in (7,8):
        torch.manual_seed(seed); a=m.generate(**p(t,voice_preset=f'v2/en_speaker_{v}'),do_sample=True)[0].float().numpy()
        if best is None or abs(len(a)/24000-8)<abs(len(best)/24000-8): best=a
    sf.write(D+k+'.wav',best/abs(best).max()*.8,24000); print(k,round(len(best)/24000,1),flush=True)
print('DONE',flush=True)
