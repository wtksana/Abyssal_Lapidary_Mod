"""Draw the launcher icon and the square Workshop cover."""
from pathlib import Path
from math import sin,cos,pi
from PIL import Image, ImageDraw, ImageFont

root=Path(__file__).resolve().parents[1]
out=root/'docs/workshop'
out.mkdir(parents=True,exist_ok=True)
ink='#081827'
gold='#f3c476'
light='#ffedbe'
def badge():
    im=Image.new('RGBA',(1024,1024))
    d=ImageDraw.Draw(im)
    def wheel(x,y):
        points=[]
        for i in range(12):
            for angle,r in [(-.48,134),(-.26,170),(.26,170),(.48,134)]:
                a=(i+angle)*pi/6
                points.append((x+r*cos(a),y+r*sin(a)))
        d.polygon(points,gold,outline=ink,width=9)
        for r,color in [(107,ink),(87,'#214057'),(51,light),(30,ink)]:
            d.ellipse((x-r,y-r,x+r,y+r),color)
    d.polygon([(110,190),(914,190),(785,860),(512,994),(239,860)],ink,gold,16)
    d.polygon([(145,230),(879,230),(770,740),(254,740)],'#183749')
    for x in [309,715]: wheel(x,527)
    for y in [762,813]:
        d.rounded_rectangle((274,y,750,y+30),8,gold)
    d.polygon([(68,168),(956,168),(921,306),(770,306),(683,370),(341,370),(254,306),(103,306)],'#c38340',ink,12)
    d.rounded_rectangle((65,158,959,224),18,light,ink,11)
    for x in [161,863]:
        d.ellipse((x-17,242,x+17,276),ink)
    a,b,c,e,f,g,h,i=(264,231),(374,82),(650,82),(760,231),(512,547),(407,245),(617,245),(512,82)
    d.polygon([a,b,c,e,f],ink,ink,34)
    for shape,color in [([a,b,g],'#3fadc2'),([g,b,i],'#abfff6'),([g,i,h],'#36dbcf'),([i,c,h],'#e2fff7'),([h,c,e],'#4dc5dc'),([a,g,f],'#11819b'),([g,h,f],'#3be5d1'),([h,e,f],'#0e6688')]:
        d.polygon(shape,color,ink,6)
    d.line([a,b,c,e,f,a],ink,14,joint='curve')
    d.polygon([(614,46),(628,125),(703,139),(628,151),(614,226),(600,151),(523,139),(600,125)],'white')
    return im

icon=badge()
tile=Image.new('RGBA',icon.size)
ImageDraw.Draw(tile).rounded_rectangle((0,0,1023,1023),192,ink)
tile.alpha_composite(icon)
tile.save(root/'assets/crusher.ico',sizes=[(n,n) for n in (16,24,32,48,64,128,256)])
cover=Image.new("RGB",(1200,1200),ink)
d=ImageDraw.Draw(cover)
for i in range(835,0,-1):
    v=(1-i/835)**1.8
    d.ellipse((600-i,427-i,600+i,427+i),(8+int(19*v),21+int(88*v),35+int(86*v)))
for r in [298,313,353]:
    d.ellipse((600-r,428-r,600+r,428+r),outline='#516461',width=2)
for i in range(72):
    a=i*pi/36
    d.line([(600+x*cos(a),428+x*sin(a)) for x in (318,350 if i%3==0 else 331)],fill='#99855c',width=3)
for x in (32,45):
    d.rounded_rectangle((x,x,1199-x,1199-x),44,outline=gold,width=3 if x==32 else 1)
cover.paste(icon.resize((644,644),Image.Resampling.LANCZOS),(278,103),icon.resize((644,644),Image.Resampling.LANCZOS))
def text(y,s,font,size,color):
    d.text((600,y),s,fill=color,font=ImageFont.truetype('C:/Windows/Fonts/'+font,size),anchor='mm')
text(858,'破碎机拓展升级','msyhbd.ttc',131,light)
text(995,'C R U S H E R   U P G R A D E S','arialbd.ttf',46,gold)
for x in range(500,701,50):
    d.polygon([(x,1060),(x+14,1074),(x,1088),(x-14,1074)],'#75e7dd')
cover.resize((1024,1024),Image.Resampling.LANCZOS).save(out/'cover.png')
