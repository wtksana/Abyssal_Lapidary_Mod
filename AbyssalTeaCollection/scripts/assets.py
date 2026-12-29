"""Build four sets of version-locked UE 5.7 packages using the installed game's schema."""
from pathlib import Path
import hashlib, struct, subprocess, sys, tempfile, shutil
from lupa.lua54 import LuaRuntime
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1]
work = root/'.work'
retoc = root.parent/'.work'/'tools/retoc.exe'
game = Path(sys.argv[1])
out = work/'payload/GCMC/Content/Paks'
target = out/'AbyssalTeaCollection_P.utoc'
source = work/'template'
assets = work/'generated-teas'
old = b'SilverBud'
drinks = LuaRuntime().execute((root/'src/AbyssalTeaCollection/Scripts/core/drinks.lua').read_text('utf8'))
teas = [(d.id.encode('ascii'), d.zh[1], d.zh[2]) for d in drinks.values()]
assert len(teas)==4

def icon(new):
    img = Image.new('RGBA',(512,512))
    g = ImageDraw.Draw(img)
    gold = '#f6dfac'
    g.ellipse((318,222,450,336),outline=gold,width=17)
    g.arc((61,340,429,451),13,167,fill=gold,width=16)
    g.rounded_rectangle((177,387,310,411),radius=10,fill=gold)
    if new == b'AbyssalTea_Catalysis':
        g.pieslice((80,62,404,394),0,180,fill='#315f37',outline=gold,width=16)
        g.ellipse((80,184,404,267),fill='#bbe568',outline=gold,width=14)
        g.arc((117,202,368,252),192,340,fill='#fbffd2',width=8)
        g.ellipse((165,22,319,176),fill='#66461e',outline='#ffcf65',width=14)
        g.line([(242,53),(242,99),(277,119)],fill=gold,width=14,joint='curve')
        g.ellipse((231,88,253,110),fill='#ffcf65')
        for points in [[(188,190),(144,184),(113,161),(96,113),(145,123),(177,149)],
                       [(296,190),(340,184),(371,161),(388,113),(339,123),(307,149)]]:
            g.polygon(points,fill='#9cdd52',outline=gold,width=6)
            g.line([points[0],points[3]],fill='#487b32',width=6)
        g.polygon([(242,280),(265,316),(242,352),(219,316)],fill=gold)
        img.save(root/'assets/catalysis.png')
        return img
    if new == b'AbyssalTea_Polish':
        g.pieslice((80,62,404,394),0,180,fill='#155449',outline=gold,width=16)
        g.ellipse((80,184,404,267),fill='#7ad7a2',outline=gold,width=14)
        g.arc((117,202,368,252),192,340,fill='#edffcb',width=8)
        g.ellipse((163,26,322,185),fill='#b3f7c8',outline=gold,width=6)
        g.ellipse((177,40,308,171),outline='#47b493',width=15)
        g.ellipse((218,81,266,129),fill=(0,0,0,0),outline=gold,width=6)
        for x,y,r in [(123,133,29),(359,77,33),(243,305,37)]:
            g.polygon([(x,y-r),(x+7,y-7),(x+r,y),(x+7,y+7),(x,y+r),(x-7,y+7),(x-r,y),(x-7,y-7)],fill=gold)
        img.save(root/'assets/polish.png')
        return img
    if new == b'AbyssalTea_Purification':
        g.pieslice((80,62,404,394),0,180,fill='#25478a',outline=gold,width=16)
        g.ellipse((80,184,404,267),fill='#66bfee',outline=gold,width=14)
        for x,y,r in [(240,98,57),(155,136,22),(316,135,24)]:
            g.polygon([(x,y-r*1.23),(x+r*.735,y+r*.18),(x-r*.735,y+r*.18)],fill='#86dbff')
            g.ellipse((x-r*.83,y-r*.26,x+r*.83,y+r*1.25),fill='#86dbff')
            g.arc((x-r*.63,y,x+r*.63,y+r),110,180,fill='white',width=max(3,r//8))
        for y in [270,299]:
            g.arc((165,y-36,320,y+47),10,170,fill='#b9efff',width=9)
        img.save(root/'assets/purification.png')
        return img
    g.pieslice((80,62,404,394),0,180,fill='#174042',outline=gold,width=16)
    g.ellipse((80,184,404,267),fill='#236c6d',outline=gold,width=14)
    g.arc((112,203,372,250),190,345,fill='#a6ffdb',width=7)
    for x,y,s in [(241,105,80),(164,133,34),(336,96,27)]:
        g.polygon([(x,y-s),(x+s*.49,y),(x,y+s),(x-s*.49,y)],fill='#6cddd3',outline=gold,width=7)
        g.polygon([(x,y-s*.78),(x,y+s*.78),(x-s*.37,y)],fill='#fff2cf')
    g.polygon([(239,288),(261,321),(239,354),(217,321)],fill=gold)
    img.save(root/'assets/tea.png')
    img.save(root/'assets/tea.ico', sizes=[(s,s) for s in [32,48,64,128,256]])
    return img

def mips(tex):
    buf = bytearray()
    for i in range(9):
        n = 256 >> i
        im = tex.resize((n,n),Image.Resampling.LANCZOS)
        if n<4: im=im.resize((4,4))
        from io import BytesIO
        b = BytesIO()
        im.save(b,format='DDS',pixel_format='DXT5')
        compressed = b.getvalue()[128:]
        assert len(compressed)==max(n*n,16)
        buf.extend(compressed)
    return buf

def u(d,i): return struct.unpack_from('<I',d,i)[0]
def pack(v): return struct.pack('<i',v)
def text(v): return pack(-len(v)-1)+v.encode('utf-16le')+b'\0\0'

def header(data, size, new, old=old):
    base = 56+u(data,52)
    end = u(data,base+8)
    assert u(data,44)==len(data) and end==base+184 and u(data,base+28)==1
    exp = u(data,base+32)
    delta = len(new)-len(old)
    count = data.count(old)
    total = delta*count
    h = bytearray(data)
    for p in (44,base+16,base+32,base+40,base+48,base+56,base+64,base+140,base+164,exp+36):
        h[p:p+4]=pack(u(h,p)+total)
    if u(data,base+180)!=0xffffffff:
        h[base+180:base+184]=pack(u(data,base+180)+total)
    h[base+8:base+12]=pack(end+delta)
    h[base+144:base+148]=pack(len(data)+total+size)
    h[exp+28:exp+32]=pack(size)
    assert old in data[56:base]
    h[52:56]=pack(u(data,52)+delta)
    for _ in range(u(data,base+4)):
        l = u(data,end)
        if old in data[end+4:end+4+l]: h[end:end+4]=pack(l+delta)
        end+=8+l
    assert end==u(data,base+40)
    return h.replace(old,new)

def build(f,new,title,description):
    dst=assets/f.relative_to(source).parent/f.name.replace(old.decode(),new.decode())
    dst.parent.mkdir(parents=True,exist_ok=True)
    d=bytearray(f.with_suffix('.uexp').read_bytes())
    assert hashlib.sha256(d).hexdigest() in {
        'f30569bb2c4faebe2e85bea05c08e9526c477a3dd0af8f81fdfa582096384440',
        'dcc3346c0bb629900e130dedf339e50f4a8e760c5c26483ce9cae16dec26f580'
    }, '游戏导出数据已变化，停止构建'
    if f.name.startswith('T_'):
        assert len(d)==5754 and b'PF_DXT5' in d
        d[10:26]=hashlib.sha256(new+b' icon').digest()[:16]
        raw=mips(icon(new))
        dst.with_suffix('.ubulk').write_bytes(raw[:81920])
        pos=138
        for i in range(2,9):
            assert u(d,pos)==i
            sz=max(16,65536>>(2*i))
            d[pos+4:pos+4+sz]=raw[81920:81920+sz]
            del raw[81920:81920+sz]
            pos+=16+sz
        assert pos==5738
    else:
        assert len(d)==303 and d[81:85].decode('utf-16le')=='银芽'
        assert u(d,202)==600 and u(d,210)==2 and d[-4:]==bytes.fromhex('c1832a9e')
        # Change only the new tea's base price. Keep the template's tier and sound.
        d[202:206]=pack(5000)
        for start in (44,105):
            d[start:start+32]=hashlib.sha256(new+bytes([start])).hexdigest()[:32].upper().encode()
        d=d[:77]+text(title)+d[87:138]+text(description)+d[198:210]+pack(0)+d[290:]
    dst.with_suffix('.uexp').write_bytes(d)
    dst.write_bytes(header(f.read_bytes(),len(d)-4,new))

def run(*args):
    subprocess.run([retoc,*args],check=True)
out.mkdir(exist_ok=True,parents=True)
run('to-legacy',game/'GCMC/Content/Paks',source,'--no-shaders','--no-script-objects','--version','UE5_7','-f','Indulgence_SilverBud')
files=list(source.rglob('*SilverBud.uasset'))
assert len(files)==2
for p in source.rglob('*.uasset'):
    digest=hashlib.sha256(p.read_bytes()).hexdigest()
    assert digest in {
        'c65c0e2871bdf15843f2b4920d73f9a510faa7a3477a398dc214a02df12f999a',
        'cbca5024c781c06d1506df68fe6aec5394fde53d5f627a5f00d4b70da9868ae9'
    }, '游戏模板已变化，停止构建'
# Each mixable drink needs its own persistent PDA_StoryVariable object.
story_name='StoryVar_Visit_LibraryIII'
story_dir=work/'template-story'
run('to-legacy',game/'GCMC/Content/Paks',story_dir,'--no-shaders','--no-script-objects','--version','UE5_7','-f',story_name)
template=next(story_dir.rglob(story_name+'.uasset'))
story_header=template.read_bytes()
story_data=template.with_suffix('.uexp').read_bytes()
assert hashlib.sha256(story_header).hexdigest()=='ad3ff344654c602949b7c3332c113cac9e19ec89cb2a7f8f3ed91941e721e1f6'
assert hashlib.sha256(story_data).hexdigest()=='08041b4ac409828c5912f2655d75f309ab1182a567fe58aef06f3f91592ebc1b'
for new,title,desc in teas:
    for f in files: build(f,new,title,desc)
    name='StoryVar_'+new.decode()
    dst=assets/template.relative_to(story_dir).parent/name
    dst.parent.mkdir(parents=True,exist_ok=True)
    data=story_data[:2]+text(title+'服用日')+story_data[-12:]
    dst.with_suffix('.uexp').write_bytes(data)
    dst.with_suffix('.uasset').write_bytes(header(story_header,len(data)-4,name.encode(),story_name.encode()))
run('to-zen',assets,target,'--version','UE5_7','-f','AbyssalTea_')
run('verify',target)
with tempfile.TemporaryDirectory(dir=work) as scratch:
    directory=Path(scratch)
    for file in list((game/'GCMC/Content/Paks').glob('*.u*'))+list(out.glob('AbyssalTeaCollection_P.*')):
        if file.stem not in ('global','GCMC-Windows','AbyssalTeaCollection_P'): continue
        shutil.copyfile(file,directory/file.name)
    run('to-legacy',directory,directory/'readback','--no-shaders','--no-script-objects','--version','UE5_7','-f','AbyssalTea_')
    originals=list(assets.rglob('*AbyssalTea_*.u*'))
    assert len(originals)==7*len(teas)
    for f in originals:
        assert f.read_bytes()==(directory/'readback'/f.relative_to(assets)).read_bytes(),f.name
    print(f"OK {len(originals)} asset roundtrip checks")
