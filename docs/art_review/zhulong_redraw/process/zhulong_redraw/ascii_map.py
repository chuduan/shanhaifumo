from PIL import Image
import colorsys, sys
chars='@%#*+=-:. '
for p in sys.argv[1:]:
    im=Image.open(p).convert('RGB')
    w,h=im.size
    cols,rows=72,36
    print('\n===',p,'===')
    for y in range(rows):
        line=''
        for x in range(cols):
            box=im.crop((x*w//cols,y*h//rows,(x+1)*w//cols,(y+1)*h//rows)).resize((1,1))
            r,g,b=box.getpixel((0,0))
            mx=max(r,g,b); mn=min(r,g,b)
            if mx>245 and mn>240: ch=' '
            elif r>150 and r>g*1.5 and r>b*1.4: ch='R'
            elif r>140 and g>90 and b<90: ch='O'
            elif g>120 and r>110 and b<110: ch='Y'
            elif b>130 and b>r*1.25: ch='B'
            elif mx<60: ch='#'
            elif mx<110: ch='X'
            elif mx<160: ch='x'
            elif mx<205: ch='.'
            else: ch=','
            line+=ch
        print(line)
