# reference voices: Bark (MIT) invents the speakers, ffmpeg changes age and size
import sys,numpy as np,soundfile as sf,torch
torch.set_num_threads(2); D=sys.argv[1]+'/'
from transformers import AutoProcessor,BarkModel
p=AutoProcessor.from_pretrained('suno/bark-small'); m=BarkModel.from_pretrained('suno/bark-small', dtype=torch.bfloat16).eval()
T={'f9':(9,"Well, I told him, dear, I've lived on this street for eighty years, and nobody has ever brought the bucket back. Not once!"),
'm3':(3,"Okay. Okay. So I think there's somebody at the door, and I really, really don't want to open it. Oh no."),
'm6':(6,"Look. I've been dealing cards since before you were born. You want to win? Hah! Everybody wants to win. Sit down."),
'm1':(1,"Oh, that's wonderful! I mean, honestly, who keeps a ladder in the kitchen? I had to sit down, I was laughing so much."),
'm7':(7,"Hello! Lovely to see you. Isn't it cold today? I don't mind it, really, you get used to it, after a while."),
'm0':(0,"Good evening. There is no hurry at all. I can wait. I have waited for most of my life, and I am quite good at it."),
'm8':(8,"No, you tell him. I'm not talking to him. I said what I said, and he knows what he did with my sandwich."),
'm4':(4,"I've been in this bathroom for eleven years. It's a good bathroom. There's a window, if you stand on the bath."),
# the accents come from Bark's speakers of other languages, speaking English
'f_de':('de_speaker_3',"Please fill in the form. Then the other form. No, in ink, dear. We do not accept tears, they smudge the paper."),
'f_es':('es_speaker_8',"Oh, darling, come in, come in! You look terrible. Sit down, tell me everything, and I will tell everybody else."),
'f_fr':('fr_speaker_1',"I do not wish to be difficult. But that is my seat, and this is my coat, and you, sir, are sitting on both."),
'f_fr2':('fr_speaker_2',"Close your eyes. Breathe in. That is the harbour, and that is the baker, and that, I am afraid, is you."),
'f_it':('it_speaker_2',"Three for a shilling! Fresh this morning! Don't squeeze it, love, it squeezes back. Who's next, please?"),
'f_it2':('it_speaker_9',"Eat something. You are too thin. In this family we eat, and we do not ask what it was. Now, who did this to you?"),
'f_pl':('pl_speaker_4',"Left here! No, your other left! Hold on to something, I have done this a hundred times and only missed twice."),
'f_pl2':('pl_speaker_6',"He was a good man, mostly on Sundays. I miss him, you know. Parts of him. Thank you for coming, take a sandwich."),
'f_ru':('ru_speaker_5',"The court will be quiet, please. I have four questions, and you will not enjoy any of them. Shall we begin?"),
'm_fr':('fr_speaker_3',"But of course, my friend! Everything is fresh, everything is from the house. You will weep. They always weep."),
'm_de':('de_speaker_4',"Good evening. We have been through your papers. It is all very good, very tidy. There is only the small matter of the knee."),
'm_it':('it_speaker_4',"Ladies and gentlemen! Look at my hands! Nothing here, nothing there. Now, who has lost a watch? Or an uncle?"),
'm_es':('es_speaker_0',"Lovely evening for it. I had a boat once, you know. Well, I had half a boat. We mostly went round in circles."),
'm_ru':('ru_speaker_3',"Big coat, big heart. That is what my mother said. Then she sold the coat. Come, lift this end, it is not heavy."),
'm_pt':('pt_speaker_5',"Man, I don't know. It's only an ear, you know? I sold it, and now I hear the sea all day. It's quite nice."),
}
for k in sys.argv[2:]:
    v,t=T[k]; v=v if isinstance(v,str) else f'en_speaker_{v}'; best=None
    for seed in (7,):
        torch.manual_seed(seed); a=m.generate(**{k_:x.to(torch.bfloat16) if hasattr(x,'dtype') and x.is_floating_point() else x for k_,x in p(t,voice_preset=f'v2/{v}').items()},do_sample=True)[0].float().numpy()
        if best is None or abs(len(a)/24000-8)<abs(len(best)/24000-8): best=a
    sf.write(D+k+'.wav',best/abs(best).max()*.8,24000); print(k,round(len(best)/24000,1),flush=True)
print('DONE',flush=True)
