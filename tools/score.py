"""Original looping cues. Modal melodies, harp partials, recorder and frame drum."""
from pathlib import Path
import subprocess
import numpy as np

sr = 24000
folder = Path(__file__).resolve().parents[1] / 'godot' / 'audio'

def render(title, bpm, roots, melody, mode):
    pulse = 60/bpm
    wave = np.zeros(round(sr*pulse*6*len(roots)))
    rng = np.random.default_rng(8)
    def note(when, pitch, length, gain, voice):
        t = np.arange(round(sr*length*pulse))/sr
        f = 440 * 2**((pitch-69)/12)
        phase = 2*np.pi*f*t
        env = np.minimum(1,t*200)*np.minimum(1,(length*pulse-t)*16)
        if voice == 'harp':
            tone = sum(np.sin(phase*i)*np.exp(-t*(2+i)) / i for i in range(1,6))
        elif voice == 'flute':
            tone = np.sin(phase+.088*np.sin(33*t))+.12*np.sin(2*phase)+.01*rng.normal(size=len(t))
            env *= np.minimum(1,t*12)
        elif voice == 'bow':
            tone = (np.sin(phase)+.3*np.sin(phase*2.003)+.18*np.sin(phase*3.001))
            env *= np.sin(np.pi*t/(length*pulse))**.7
        else:
            tone = (np.sin(2*np.pi*(70*t-21*t*t))+.3*rng.normal(size=len(t)))*np.exp(-9*t)
        pos = np.arange(len(t))+int(sr*pulse*when)
        wave[pos%len(wave)] += gain*tone*env
    for i, root in enumerate(roots):
        start = i*6
        note(start,root,6,.22,'bow')
        note(start,root+7,6,.13,'bow')
        for beat, interval in enumerate([12,19,24,27,24,19]):
            note(start+beat,root+interval,3,.22,'harp')
            if mode=='boss' or (mode=='road' and beat in [0,3]):
                note(start+beat,42,1.4,.42 if beat%3==0 else .17,'drum')
        for beat, pitch in enumerate(melody[i%len(melody)]):
            if pitch:
                note(start+beat*2,pitch,1.9,.22 if mode!='winter' else .16,'flute')
                if mode=='boss':
                    note(start+beat*2,pitch-12,1.98,.32,'bow')
    wave += np.roll(wave, int(sr*.131))*.18+np.roll(wave,int(sr*.226))*.11
    wave *= .78/np.max(np.abs(wave))
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3',str(folder/('music_'+title+'.ogg'))],input=wave.astype('<f4').tobytes(),check=True)

render('winter',124,[38,34,41,36,38,34,36,33,38,41,34,36,38,34,33,38],
       [[74,0,69],[65,67,69],[72,69,65],[67,0,64],[65,69,74],[77,76,74],[72,67,64],[69,0,0]],'winter')
render('road',165,[45,43,41,45,38,41,43,45,48,43,41,40,38,41,43,45],
       [[69,72,76],[79,76,74],[72,69,65],[69,0,64],[65,67,69],[72,77,76],[74,71,67],[69,0,0]],'road')
render('boss',188,[38,39,38,36,34,36,38,33,38,39,41,43,45,39,33,38],
       [[62,62,65],[63,67,70],[69,65,62],[60,63,67],[70,69,65],[67,63,60],[62,65,69],[73,0,69]],'boss')
