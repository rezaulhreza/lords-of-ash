"""Voices the script with Kokoro (Apache-2.0), then ages, deepens or echoes each line with ffmpeg.
usage: python make_voice.py model.onnx voices.bin out_dir"""
import sys,subprocess,os,tempfile
import numpy as np, wave
from kokoro_onnx import Kokoro
k=Kokoro(sys.argv[1],sys.argv[2]); out=sys.argv[3]
HALL="aecho=0.8:0.6:61|97|143:0.28|0.2|0.13"
FX={'nar':"asetrate=24000*0.93,aresample=44100,atempo=1.02,lowshelf=g=3:f=180,"+"aecho=0.85:0.5:83|131:0.13|0.08",
'maren':"asetrate=24000*0.97,aresample=44100,tremolo=f=6.5:d=0.13,vibrato=f=5.5:d=0.06,highpass=f=130,aecho=0.9:0.4:47:0.08",
'vorgan':"asetrate=24000*0.66,aresample=44100,atempo=1.12,lowshelf=g=8:f=140,acrusher=bits=12:mode=log:aa=1:mix=0.18,"+HALL+",alimiter=limit=0.93",
'whisper':"asetrate=24000*0.9,aresample=44100,highpass=f=700,afftfilt=real='hypot(re,im)*cos(random(0)*6.28)':imag='hypot(re,im)*sin(random(1)*6.28)':win_size=512:overlap=0.75,"+HALL}
L=[('nar_01','nar','bm_george',.80,"In Valdreth, the kings could not die. So the kingdom died in their place."),
('nar_02','nar','bm_george',.80,"Five still sit upon the thrones of ash. Their armies march for no one. Their bells have stopped."),
('nar_03','nar','bm_george',.80,"You were a knight, once. They buried you beneath the cathedral, so your name would be forgotten with your bones."),
('nar_04','nar','bm_george',.76,"But the ash remembers. Rise."),
('nar_win','nar','bm_george',.78,"The Iron Tyrant is broken. Four thrones remain, and the ash is still falling."),
('maren_01','maren','bf_emma',.82,"A knight? No. No, they stopped sending knights a long time ago."),
('maren_02','maren','bf_emma',.82,"I am Maren. I rang the bell here, until Vorgan took it down and hammered it into his crown."),
('maren_03','maren','bf_emma',.82,"The castle gate has a keeper. The Castellan lost his head to the king's own hammer, and he guards the bridge still. Watch his shoulders. They tell you when he means to swing."),
('maren_04','maren','bf_emma',.82,"Take this. My husband carried it to the wall, and only the flask came home."),
('maren_05','maren','bf_emma',.82,"When you see him, do not run from the hammer. Run toward it. He is slow to turn, and he hates to be close to anything living."),
('maren_06','maren','bf_emma',.80,"I heard it. The whole valley heard it. Thank you, knight. I will ring something for you, if I can find a bell."),
('vorgan_01','vorgan','am_onyx',.80,"Another grave that would not stay shut."),
('vorgan_02','vorgan','am_onyx',.78,"Kneel. Or be made to."),
('vorgan_03','vorgan','am_onyx',.88,"You break the armour. You do not break the king!"),
('vorgan_04','vorgan','am_onyx',.80,"Return to the ash."),
('vorgan_05','vorgan','am_onyx',.70,"At last. The bell is quiet."),
('vorgan_06','vorgan','am_onyx',.92,"Enough!"),
('whisper_01','whisper','bf_isabella',.8,"He is still sitting there. He is still sitting there."),
('whisper_02','whisper','bm_lewis',.8,"Do not wake the king."),
('whisper_03','whisper','bf_isabella',.8,"The door was never locked. We were afraid to open it.")]
for n,fx,v,sp,t in L:
    a,sr=k.create(t,voice=v,speed=sp,lang='en-gb'); f=tempfile.mktemp('.wav'); w=wave.open(f,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((np.clip(a,-1,1)*32000).astype('<i2').tobytes()); w.close()
    e=FX[fx].replace('24000',str(sr)); r=subprocess.run(['ffmpeg','-y','-v','error','-i',f,'-af',e+',loudnorm=I=-17:TP=-1.5,apad=pad_dur=0.35','-ar','44100','-c:a','libmp3lame','-b:a','128k',f'{out}/{n}.mp3'],capture_output=True,text=True); os.remove(f); print(n,round(len(a)/sr,1),r.stderr[:200])
