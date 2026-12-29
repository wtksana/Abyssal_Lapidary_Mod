"""Draw the mod's compass and mineral emblem without game assets."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import math,random
random.seed(412)
target=Path('docs/workshop')
target.mkdir(exist_ok=True,parents=True)
Path('assets').mkdir(exist_ok=True)
im=Image.new('RGB',(1200,1200))
d=ImageDraw.Draw(im)
for i in range(1200):
    t=abs(505-i)/720
    d.line((0,i,1199,i),fill=tuple(int(v*(1-t*.69)) for v in (22,50,56)))
gold='#eec98f'
for layer in range(5):
    y=525+layer*73
    pts=[(x,int(y+math.sin(x/94+layer)*48+random.randrange(80))) for x in range(0,1241,40)]
    d.polygon(pts+[(1240,1200),(0,1200)],(14-layer,36-4*layer,43-4*layer))
for _ in range(150):
    x=random.randint(20,1180);y=random.randint(20,825)
    r=random.choice([1,1,2,3])
    d.ellipse((x-r,y-r,x+r,y+r),fill='#947953')
def point(a,r):
    t=math.radians(a)
    return (600+math.sin(t)*r,458-math.cos(t)*r)
for r,w in [(346,2),(332,7),(292,2)]:
    d.ellipse((600-r,458-r,600+r,458+r),outline=gold,width=w)
for a in range(0,360,5):
    d.line((point(a,325),point(a,300 if a%30==0 else 314)),fill=gold,width=4 if a%30==0 else 2)
for a in range(0,360,45):
    tip=point(a,410 if a%90==0 else 318)
    d.polygon([tip,point(a-22,165),(600,458)],'#e5af72')
    d.polygon([tip,point(a+22,165),(600,458)],'#84613c')
    d.line([point(a-22,165),tip,point(a+22,165)],gold,3)
def crystal(x,y,k,angle,colors):
    def p(dx,dy):return (x+k*(dx*math.cos(angle)-dy*math.sin(angle)),y+k*(dy*math.cos(angle)+dx*math.sin(angle)))
    a,b,c,e,f,g,h=[p(*z) for z in [(0,-505),(125,-345),(112,-62),(0,12),(-112,-62),(-125,-345),(-23,-287)]]
    for vs,color in zip(([a,b,h],[a,g,h],[g,h,e,f],[h,b,c,e]),colors):
        d.polygon(vs,color)
        d.line(list(vs)+[vs[0]],'#b6f4ec',4)
crystal(560,640,.68,-.67,['#91dae1','#c5f5ec','#165c73','#337e9e'])
crystal(646,661,.73,.65,['#bef2ef','#56adb9','#145065','#167689'])
crystal(600,709,1.08,.05,['#90efd8','#e7fff1','#298e8a','#145768'])
for r in (24,35):d.rectangle((r,r,1199-r,1199-r),outline='#a98352',width=2)
for text,y,size,color in [('矿物猎人拓展升级',945,118,gold),('M I N E R A L   H U N T E R   U P G R A D E S',1080,38,'#a1c4c1')]:
    font=ImageFont.truetype('C:/Windows/Fonts/msyhbd.ttc',size)
    d.text((600,y),text,anchor='mm',font=font,fill=color)
im.save(target/'cover.jpg',quality=95)
im.crop((170,28,1030,888)).save('assets/hunter.ico',sizes=[(s,s) for s in (16,24,32,48,64,128,256)])
