#!/usr/bin/env python3
"""Build short, layered combat sound effects for Stickman Chaos."""
import math, random, struct, wave
from pathlib import Path
RATE=24000
OUT=Path("assets/audio")
OUT.mkdir(parents=True,exist_ok=True)
random.seed(4107)

def write(name, duration, synth):
    frames=bytearray()
    for i in range(int(RATE*duration)):
        t=i/RATE
        v=max(-0.94,min(0.94,synth(t,duration)))
        sample=int(v*32767)
        frames.extend(struct.pack("<hh",sample,sample))
    with wave.open(str(OUT/(name+".wav")),"wb") as f:
        f.setnchannels(2); f.setsampwidth(2); f.setframerate(RATE); f.writeframes(frames)

def env(t,d,a=.004,r=.12):
    return min(1,t/a)*min(1,max(0,(d-t)/r)) if t<d else 0
def noise(): return random.uniform(-1,1)
def sweep(t,a,b,d): return a+(b-a)*min(1,t/d)
def punch(t,d):
    e=env(t,d,.002,.10); f=sweep(t,115,48,.09)
    return e*(math.sin(2*math.pi*f*t)*.55+noise()*.30)*.75
def heavy(t,d):
    e=env(t,d,.003,.24); f=sweep(t,72,31,.22)
    crack=noise()*.28*math.exp(-t*38)
    return e*(math.sin(2*math.pi*f*t)*.62+math.sin(2*math.pi*f*2.03*t)*.18+crack)*.9
def whoosh(t,d):
    e=env(t,d,.035,.09); n=noise()
    carrier=math.sin(2*math.pi*sweep(t,180,720,d)*t)
    return e*(n*.34+carrier*.38)*.58
def magic(t,d):
    e=env(t,d,.02,.22)
    f=sweep(t,260,920,d)
    return e*(math.sin(2*math.pi*f*t)*.36+math.sin(2*math.pi*f*1.51*t)*.18+noise()*.06)*.65
def projectile(t,d):
    e=env(t,d,.004,.11); f=sweep(t,740,280,d)
    return e*(math.sin(2*math.pi*f*t)*.48+noise()*.12)*.62
def explosion(t,d):
    e=env(t,d,.002,.32); low=math.sin(2*math.pi*sweep(t,58,27,.25)*t)
    rumble=noise()*.32*math.exp(-t*8)
    snap=noise()*.24*math.exp(-t*42)
    return e*(low*.58+rumble+snap)*.9
def hit(t,d):
    e=env(t,d,.001,.075); f=sweep(t,220,85,.07)
    return e*(math.sin(2*math.pi*f*t)*.50+noise()*.22)*.68
def defeat(t,d):
    e=env(t,d,.006,.25); f=sweep(t,390,92,d)
    return e*(math.sin(2*math.pi*f*t)*.48+math.sin(2*math.pi*f*.5*t)*.22)*.62

write("player_punch",.19,punch)
write("enemy_impact",.34,heavy)
write("dash_whoosh",.28,whoosh)
write("special_power",.48,magic)
write("energy_projectile",.22,projectile)
write("boss_explosion",.52,explosion)
write("fighter_hit",.16,hit)
write("enemy_defeat",.36,defeat)
print("Generated 8 short stereo combat SFX files in assets/audio/")
