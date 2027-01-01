from pathlib import Path
import wave,numpy as np,json
lab=Path(__file__).resolve().parent
groups={'Motion':'choose back gear daily jump landing sprint dodge board board_off'.split(),'Boss':'metronome aurelia golem typhon ignis leviathan conductor'.split(),'Beam':['beam%03d'%n for n in [1,*range(10,101,10)]]}
clips=[]
index=[]
for g,names in groups.items():
 for k in names:
  p=lab/'Sounds'/(k+'.wav')
  with wave.open(str(p)) as w:
   assert (w.getnchannels(),w.getsampwidth(),w.getframerate())==(1,2,48000)
   a=np.frombuffer(w.readframes(w.getnframes()),'<i2')
   t=sum(len(c) for c in clips)/48000
   assert np.max(np.abs(a.astype(float)))<30000
   index.append([g,k,round(t,3),round(len(a)/48000,3)])
   clips.extend([a,np.zeros(14160,'<i2')])
 clips.append(np.zeros(16960,'<i2'))
with wave.open(str(lab/'Audition.wav'),'wb') as w:
 w.setparams((1,2,48000,0,'NONE','not compressed'))
 w.writeframes(np.concatenate(clips).astype('<i2').tobytes())
(lab/'cues.json').write_text(json.dumps(index,indent=1))
print(index[10],index[17],index[-1])
