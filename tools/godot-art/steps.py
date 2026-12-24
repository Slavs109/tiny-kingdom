"""Original footsteps for each kind of ground, a heavy thud and a soft pop for the counters. Made from filtered noise."""
import numpy as np, subprocess, os
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/audio/'); SR=44100; rng=np.random.default_rng(9)
def noise(n,lo,hi):
    f=np.fft.rfft(rng.normal(0,1,n)); q=np.fft.rfftfreq(n,1/SR); f*=np.exp(-(np.maximum(0,lo-q)/(lo*.4+1))**2)*np.exp(-(np.maximum(0,q-hi)/(hi*.4))**2); y=np.fft.irfft(f,n); return y/np.abs(y).max()
def env(n,at,rise,fall): t=np.arange(n)/SR-at; return np.where(t<0,0,np.minimum(1,t/rise)*np.exp(-np.maximum(0,t-rise)/fall))
def tone(n,f0,f1,fall): t=np.arange(n)/SR; return np.sin(2*np.pi*(f1*t+(f0-f1)*fall*(1-np.exp(-t/fall))))*np.exp(-t/fall)
def save(name,y,peak):
    y=y/np.abs(y).max()*peak; y[-400:]*=np.linspace(1,0,400); b=(y*32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','4',A+'sfx_'+name+'.ogg'],input=b,check=True)
n=int(.2*SR)
save('step_grass',noise(n,900,5200)*(env(n,.0,.012,.030)+.7*env(n,.045,.010,.028))+.5*noise(n,60,240)*env(n,0,.004,.03),.34)
save('step_snow',sum(noise(n,1500,6500)*env(n,.012*i,.002,.010)*rng.uniform(.4,1) for i in range(8))+.3*noise(n,80,300)*env(n,0,.004,.04),.36)
save('step_wood',.9*tone(n,190,120,.030)+.5*tone(n,430,360,.016)+.25*noise(n,500,2600)*env(n,0,.001,.010),.42)
save('step_stone',.6*noise(n,1200,4200)*env(n,0,.001,.009)+.35*noise(n,2200,6000)*env(n,.030,.002,.016)+.5*tone(n,150,90,.018),.36)
n=int(.4*SR); save('thud',tone(n,150,44,.10)+.55*noise(n,70,700)*env(n,0,.002,.05)+.25*noise(n,900,3600)*env(n,0,.001,.018),.85)
n=int(.14*SR); save('pop',tone(n,520,940,.035)+.15*noise(n,1500,5000)*env(n,0,.001,.006),.40)
