"""Render original mono effects with numpy and ffmpeg. No samples or network."""
from pathlib import Path
import subprocess
import numpy as np
out = Path(__file__).resolve().parents[1] / "godot" / "audio"
rng = np.random.default_rng(421)
sr = 22050
def sound(name, seconds, make):
    t = np.arange(int(sr*seconds)) / sr
    x = make(t, rng.normal(size=len(t)))
    x = np.tanh(x) * np.clip(np.minimum(t,seconds-t)*200,0,1)
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(sr),"-ac","1","-i","-","-c:a","libvorbis","-q:a","3",str(out/(name+".ogg"))],input=x.astype("<f4").tobytes(),check=True)
def smooth(x,n):
    return np.convolve(x,np.ones(n)/n,mode="same")
sound("sfx_step",.18,lambda t,n:smooth(n,11)*np.exp(-t*36)*.56)
sound("sfx_arrow",.44,lambda t,n:smooth(n,3)*np.exp(-((t-.12)/.06)**2)*.45+smooth(n,18)*np.exp(-abs(t-.34)*85))
sound("sfx_bark",.38,lambda t,n:(np.sin(6.28*(490*t-530*t*t))+.45*np.sin(6.28*(970*t-980*t*t))+smooth(n,6))*np.exp(-((t-.11)/.072)**2)*.62)
sound("sfx_spell",.96,lambda t,n:sum(np.sin(6.28*f*(t+.21*t*t))*np.exp(-3*t)*.16 for f in [523,659,784,1046]))
sound("amb_rain",14,lambda t,n:(smooth(n,3)*.15+smooth(n,32)*.2+smooth(n,172)*np.exp(-abs(t-7)*1.45)*3))
sound("sfx_thunder",2.8,lambda t,n:smooth(n,140)*np.exp(-t*1.5)*8+smooth(n,11)*np.exp(-t*9))
