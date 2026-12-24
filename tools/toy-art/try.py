import sys,time; from cast import *; from beasts import *; from places import *
for k in sys.argv[1:]:
    t=time.time(); clear(); studio(); d,i=k.split(':'); (SOLO[i] if d=="SOLO" else globals()[d][int(i)])(); shoot('try_'+k.replace(':','_')); print('T',k,round(time.time()-t,1))
