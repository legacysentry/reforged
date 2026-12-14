"""Original layered combat effects for the fantasy Sentinel."""
import array, math, random, wave
random.seed(4096)
for file, dur in [('aether',.39), ('confirm',.17)]:
    result=array.array('h')
    low=0.
    for i in range(round(44100*dur)):
        t=i/44100
        n=random.uniform(-1,1)
        low+=.38*(n-low)
        def chord(f,decay):
            return math.sin(math.tau*f*t)*math.exp(-t*decay)
        if file=='aether':
            v=.68*chord(90+120*math.exp(-t*42),19)+.18*chord(415,18)+.9*low*math.exp(-t*15)+.25*n*math.exp(-t*66)+.09*chord(1701,13)
        elif file=='confirm':
            v=chord(1350,44)*.35+chord(2250,36)*.3+low*math.exp(-t*66)*.6
        result.append(int(27500*math.tanh(v)*min(1,t*2800,(dur-t)*160)))
    with wave.open(file+'.wav','w') as stream:
        stream.setparams((1,2,44100,0,'NONE',''))
        stream.writeframes(result.tobytes())
