"""Software frame encoder vs independent serial sampling; not RTL simulation."""
from random import Random
CPB=8
def encode(data,stop=1):
    bits=[0]+[(data>>i)&1 for i in range(8)]+[stop]
    return [b for b in bits for _ in range(CPB)]
def decode(samples):
    assert len(samples)==10*CPB
    if samples[CPB//2]!=0:return None,False
    data=sum(samples[(i+1)*CPB+CPB//2] << i for i in range(8))
    bad=samples[9*CPB+CPB//2]!=1
    return (None if bad else data),bad
def run():
    cases=0
    for x in range(256):
        for stop in (0,1):
            assert decode(encode(x,stop))==((x if stop else None),not stop)
            cases+=1
    rng=Random(42)
    for _ in range(1000):
        x=rng.randrange(256);frame=encode(x)
        # Perturb only non-center samples to exercise sampling policy.
        for _ in range(4):
            i=rng.randrange(len(frame))
            if i%CPB!=CPB//2:frame[i]^=1
        assert decode(frame)==(x,False);cases+=1
    false_start=encode(42);false_start[CPB//2]=1;assert decode(false_start)==(None,False);cases+=1
    print(f"PASS: {cases} software frames; all 256 bytes with both stop-bit values.")
    print("Reference-model checks only; RTL/UVM simulation pending.")
if __name__=="__main__":run()
