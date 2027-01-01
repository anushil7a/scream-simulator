"""Original energy bursts. Run in the kit with python -I -B beam.py.
No samples, presets, game recordings, microphone access or playback.
"""
from pathlib import Path
import os, hashlib, wave
import numpy as np
HERE = Path(__file__).resolve().parent
import pedalboard as pb
SR = 48000
TAU = 2 * np.pi

def carrier():
    # Only the reviewed Surge XT 1.4.2 x64 instrument is supported.
    vst = Path(os.environ["SURGE_XT_VST3"]).resolve(strict=True)
    if hashlib.sha256(vst.read_bytes()).hexdigest() != "74af077af2ef0302e6957f95a70e19e695e0cd0d6e029b31ece69a54bc150957":
        raise RuntimeError("Unexpected instrument. Check the pinned Surge XT release.")
    synth = pb.load_plugin(str(vst))
    seed = synth.process([(bytes([144,42,80]),0.),(bytes([128,42,0]),2.9)],
        duration=3.2,sample_rate=SR,num_channels=2,buffer_size=512)[0]
    assert .001 < np.max(abs(seed)) < .92
    return seed

# Decay, ignition, throat, modulation, turbulent sideband, secondary crackle timings
SHAPES = [
 (1,.32,515,184,0,0,[]),
 (10,.38,690,162,17,.18,[.086]),
 (20,.41,420,220,24,.21,[.063,.134]),
 (30,.51,970,140,9,.33,[.024,.095,.18]),
 (40,.48,340,89,16,.47,[.139]),
 (50,.59,810,126,30,.58,[.065,.103,.152,.227]),
 (60,.55,485,119,8,.62,[.132,.19]),
 (70,.64,585,99,24,.69,[.06,.139,.244]),
 (80,.72,365,82,15,.75,[.016,.178,.249,.402]),
 (90,.76,1060,110,36,.86,[.026,.047,.085,.155,.278,.352]),
 (100,.88,760,75,13,1.,[.052,.11,.146,.186,.225,.333,.511]),
]

def norm(x):
    return x / max(.0001, np.mean(x*x)**.5)

def render(seed, spec):
    level,length,edge,base,rate,weight,cracks=spec
    t=np.arange(round(SR*length))/SR
    r=np.random.default_rng(7000+level)
    def band(lo,hi):
        a=r.normal(size=len(t)).astype(np.float32)
        return norm(pb.Pedalboard([pb.HighpassFilter(lo),pb.HighpassFilter(lo),pb.LowpassFilter(hi),pb.LowpassFilter(hi)])(a,SR))
    def hit(s,tau,attack=.0019):
        u=np.maximum(t-s,0)
        return (1-np.exp(-u/attack))*np.exp(-u/tau)
    air,grit,throat=band(1900,4200),band(650,1850),band(105,460)
    k=weight
    # Sweep a raw Surge oscillator with an irregular pressure envelope.
    tau=.042+.074*k
    f=base+(edge-base)*np.exp(-t/tau)
    if level==1: f=175+160*np.exp(-t/.035)
    # Alternate suction, ricochet, forked launch and dense pressure attacks.
    if level==10: f=base*.8+245*(1-np.exp(-t/.1))
    if level==30: f=134+380*np.exp(-t/.029)+212*np.exp(-((t-.123)/.049)**2)
    if level==40: f=base+120*np.exp(-t/.039)
    if level==60: f=174+52*np.sin(t*34)*np.exp(-t*4)+130*np.exp(-t/.047)
    if level==80: f=94+96*np.exp(-t/.08)+75*t
    if level==90: f=175+128*np.exp(-t/.049)+62*np.sin(48*t)
    if level==100: f=104+78*np.exp(-t/.034)+310*np.exp(-((t-.122)/.055)**2)
    if level==20: f*=1+.54*np.exp(-((t-.124)/.055)**2)
    if level==50: f+=335*np.exp(-((t-.19)/.073)**2)
    if level==70: f*=1+.38*np.sin(38*t)*np.exp(-3*t)
    if level==90: f+=310*np.exp(-((t-.235)/.041)**2)
    if level==100: f+=175*np.exp(-((t-.193)/.052)**2)
    f*=1+.017*np.sin(98*t)+.011*grit
    sweep=np.cumsum(f)/SR
    flutter=1-k*.62*np.sin(np.pi*(rate*t-4*t*t))**4
    phase=np.cumsum((1.65+1.1*k)*f)/SR
    warp=(.045+k*.085)*np.sin(TAU*phase+throat*.12)
    body=np.interp(5600+(sweep+warp/TAU)*SR/92.499,np.arange(len(seed)),seed)
    ion=norm(pb.LowpassFilter(1460+240*k)(body.astype('float32'),SR))
    recoil=.5*grit*hit(.003,.064+.06*k)+(.78+.55*k)*throat*hit(.009,.09+.19*k,.007)
    pinch=norm(np.sin(TAU*np.cumsum(62+106*np.exp(-t/.034))/SR))*(.12+.35*k)*hit(.002,.09)
    splinters=air*hit(0,.009)*.21
    for j,x in enumerate(cracks):
        splinters+=(.082*air+.046*grit)*hit(x,.015+.018*k,.0008)*(.91**j)
    # Phase-shift the parallel carrier to soften the exposed sawtooth.
    shaped=norm(pb.HighpassFilter(790)(ion.astype("float32"),SR))
    arc=(.16*ion+.17*shaped)*flutter*hit(.003,.10+.12*k,.006)
    lift=np.minimum(1,t/(.080+.09*k))
    lift=lift*lift*(3-2*lift)
    glint=(2.1+level*.007)*f+460*lift
    tracer=np.sin(TAU*np.cumsum(glint)/SR+.24*np.sin(TAU*sweep*2.4))
    arc+=.42*tracer*hit(.002,.042+.026*k,.004)
    arc+=.31*norm(np.sin(TAU*sweep*.57+.20*warp))*hit(.001,.084+.09*k,.004)
    blast=(recoil+pinch)*(.16+.11*flutter)+arc+splinters
    if level in [30,70,90,100]:
        blast+=.34*norm(np.sin(TAU*(sweep*1.409)+.56*warp))*hit(.04,.148)*flutter
    if level in [40,80,100]:
        blast+=.11*throat*hit(.126,.126,.012)
    # A rising filament sits in front of the pressure drop. Give the higher
    # ranks separate sweeps rather than stacking the same onset more loudly.
    ribbon={1:0,10:.13,20:.31,30:.44,40:.05,50:.53,60:.22,70:.34,80:.33,90:.62,100:.46}[level]
    freq=base*1.53+(290+350*k)*(1-np.exp(-t/(.07+.32*k)))
    if level in (30,60,80): freq*=1+.08*np.sin(t*55)
    coil=np.sin(TAU*np.cumsum(freq)/SR+.54*np.sin(TAU*sweep*.43))
    blast+=.52*coil*ribbon*np.sin(np.pi*t/length)**1.2*flutter
    vortex=pb.BandpassFilter(590+level*6,.9)(grit.astype("float32"),SR) if hasattr(pb,"BandpassFilter") else grit
    whoosh=np.sin(np.pi*t/length)**.74
    turbulence=(.027+.015*k)*vortex+.013*air+.043*throat
    blast+=(whoosh**1.45)*turbulence*(.8+.20*np.cos((24+level*.23)*t+.18*throat))
    # A short widening reflection, then a distinct suction sound on release.
    delay=int(SR*(.026+.043*k))
    blast[delay:]+=.29*blast[:-delay].copy()
    blast+=(air*.06+grit*.08)*np.exp(-((t-.12*length)/(.084*length))**2)
    dry=np.tanh(blast*.59)*np.clip(t/.007,0,1)
    y=pb.Pedalboard([pb.HighpassFilter(70),pb.PeakFilter(3150,-2.8,.75),
        pb.Reverb(room_size=.14+.22*k,wet_level=.038+.045*k,dry_level=.83,damping=.78),
        pb.Compressor(threshold_db=-16,ratio=2.8,attack_ms=5,release_ms=55)])(dry.astype('float32'),SR)
    y*=np.clip(t/.001,0,1)*np.clip((length-t)/(.055+.085*k),0,1)**2
    y*=10**((-9+1.4*k)/20)/np.max(abs(y))
    y[0]=y[-1]=0
    return y

def save(file,y):
    file.parent.mkdir(exist_ok=True)
    assert np.isfinite(y).all() and np.max(abs(y))<.65
    with wave.open(str(file),"wb") as w:
        w.setparams((1,2,SR,0,"NONE","not compressed"))
        w.writeframes(np.rint(y*32767).astype("<i2").tobytes())

if __name__=='__main__':
    seed=carrier()
    for spec in SHAPES:
        save(HERE/'Sounds'/('beam%03d.wav'%spec[0]),render(seed,spec))
    print("Rendered 11 beam attacks")
