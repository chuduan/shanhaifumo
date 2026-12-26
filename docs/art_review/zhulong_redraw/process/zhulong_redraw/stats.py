from PIL import Image
import numpy as np, sys
for p in sys.argv[1:]:
    a=np.asarray(Image.open(p).convert('RGB')).astype(np.int16)
    h,w,_=a.shape
    corners=np.concatenate([a[:24,:24].reshape(-1,3),a[:24,-24:].reshape(-1,3),a[-24:,:24].reshape(-1,3),a[-24:,-24:].reshape(-1,3)])
    print(p, 'corners min/mean/max', corners.min(axis=0), corners.mean(axis=0).round(1), corners.max(axis=0))
    nearw=(a.min(axis=2)>235)
    print('  nearwhite %', round(100*nearw.mean(),1), '>250', round(100*(a.min(axis=2)>250).mean(),1))
    # bbox of non-nearwhite
    ys,xs=np.where(~nearw)
    print('  bbox', (xs.min(),ys.min(),xs.max(),ys.max()) if len(xs) else None, 'coverage', round(100*(~nearw).mean(),1))
    # dominant hue buckets
    import colorsys
    flat=a.reshape(-1,3)[::37]
    import collections
    cats=collections.Counter()
    for r,g,b in flat:
        mx=max(r,g,b); mn=min(r,g,b)
        if mn>235: cats['white']+=1
        elif mx<70: cats['black']+=1
        elif r>g*1.35 and r>b*1.35: cats['red']+=1
        elif r>g*1.2 and g>b*1.2: cats['gold/orange']+=1
        elif b>r*1.15: cats['blue']+=1
        else: cats['grey']+=1
    print('  cats', {k:round(100*v/len(flat),1) for k,v in cats.items()})
