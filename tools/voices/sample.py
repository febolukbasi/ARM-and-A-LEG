"""First voice sample: ten people, one line each. Kokoro model and voices are Apache 2.0 (github.com/thewh1teagle/kokoro-onnx, release model-files-v1.0)."""
import numpy as np, soundfile as sf, subprocess, json, re
from kokoro_onnx import Kokoro
import os; D=os.environ.get('VOICE_DIR','voice_work')+'/'      # holds kokoro.onnx and voices.bin; not in the repo
k=Kokoro(D+'kokoro.onnx',D+'voices.bin'); V=k.get_voice_style
mix=lambda **w: sum(V(n)*x for n,x in w.items())
P=lambda r: f"rubberband=pitch={r}"
# person: voice, speed, effect, lang
C={'tony':(mix(am_onyx=.6,am_fenrir=.4),.94,P(.93),'en-us'),
 'barry':(mix(bm_fable=.6,bm_lewis=.4),1.02,P(1.07),'en-gb'),
 'elbows':(mix(bf_emma=.5,bf_isabella=.5),.92,P(.92),'en-gb'),
 'desmond':(mix(am_puck=.7,bm_fable=.3),1.08,P(1.14),'en-gb'),
 'nigel':(mix(bm_daniel=.6,am_echo=.4),1.22,P(1.12),'en-gb'),
 'mikel':(mix(am_adam=1.),1.0,P(.95),'en-us'),'miker':(mix(am_michael=.7,am_liam=.3),1.05,P(1.09),'en-us'),
 'pim':(mix(bm_george=.6,am_santa=.4),.86,P(.94)+",aecho=0.8:0.7:45|80|130:0.35|0.25|0.15",'en-gb'),
 'gary':(mix(bm_lewis=.5,bm_daniel=.5),.98,'anull','en-gb'),
 'whole':(mix(bm_george=.8,bm_daniel=.2),.88,P(.96),'en-gb')}
SHAKE={'elbows':(4.6,.0009),'nigel':(7.0,.0011)}
def shake(a,sr,f,depth):
    t=np.arange(len(a))/sr; return np.interp(t+depth*np.sin(2*np.pi*f*t)*(1+.4*np.sin(2*np.pi*1.3*t)),t,a).astype('f4')
L=[('tony','Two-Finger Tony',"Table's open. So's the wound on the last fellow."),
 ('barry','Raw Barry',"Oh, hello! Mind the seat, I was just peeling myself off it."),
 ('elbows','Grandma Elbows',"Don't hug me. Eleven elbows. You'd need a map."),
 ('desmond','Giggling Desmond',"Hee hee hee! Sorry. A man asked for the soup of the day, and I said: you'll see him in a minute. Hee hee!"),
 ('nigel','Nervous Nigel',"Oh no. A customer. Welcome. I hate this. Everything's for sale. Please don't tell anyone!"),
 ('mikel','Two Mikes',"Tell him I'm not talking to him."),('miker','Two Mikes',"Tell him I noticed."),
 ('pim','Old Pim',"Occupied. ... Pim. I rent the bathroom. You rent the rest. We share the draught."),
 ('whole','Inspector Whole',"Good evening. Two arms, two legs, all original. I'm in no hurry. I never am."),
 ('gary','Gary',"Hi, I'm Gary. I had a sandwich earlier. It was fine.")]
SR=24000; out=[np.zeros(int(.5*SR),'f4')]; t=.5; cues=[]
for i,(w,name,txt) in enumerate(L):
    v,sp,fx,lang=C[w]; a,sr=k.create(txt,voice=v,speed=sp,lang=lang)
    if w in SHAKE: a=shake(a,sr,*SHAKE[w])
    sf.write(D+'a.wav',a,sr); subprocess.run(['ffmpeg','-y','-loglevel','error','-i',D+'a.wav','-af',fx+',loudnorm=I=-17:TP=-2,aresample=24000',D+'b.wav'],check=True)
    b,_=sf.read(D+'b.wav',dtype='f4'); d=len(b)/SR; w1=len(txt.split())
    print(f"{name:18s} {d:5.1f}s  {w1/d:4.1f} words/s  rms {20*np.log10(np.sqrt((b**2).mean())):.1f} dB peak {abs(b).max():.2f}")
    gap=.25 if w=='mikel' else .75
    e=[float(np.sqrt((b[j:j+800]**2).mean())) for j in range(0,len(b),800)]
    cues.append(dict(who=w,name=name,text=txt.replace(' ... ',' '),start=t,end=t+d,gap=gap,loud=e)); out+=[b,np.zeros(int(gap*SR),'f4')]; t+=d+gap
a=np.concatenate(out); sf.write(D+'sample.wav',a,SR); json.dump(dict(length=t,cues=cues),open(D+'cues.json','w')); print('total',round(t,1))
