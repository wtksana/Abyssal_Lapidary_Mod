"""Build one independent crusher unit against the exact Steam 27480323 template."""
from pathlib import Path
from struct import pack, unpack_from, pack_into
import hashlib, re, subprocess, sys, tempfile, shutil

root = Path(__file__).resolve().parents[1]
work = root/'.work'
tool = root.parent/'.work/tools/retoc.exe'
asset = 'HouseUpgradeUnit_BetterCrusher'
package = '/Game/AGCMC/HouseUpgrade/'+asset
prices = {
    6: [(4,90000,9000,150,[(4,10000),(0,2000),(3,200)]),
        (5,120000,18000,180,[(4,15000),(0,3000),(3,500)])],
    7: [(3,1.05,7200,120,[(0,1500),(3,200)]),
        (4,1.2,13500,150,[(3,350),(1,150),(33,80)]),
        (5,1.5,24000,180,[(3,600),(33,200),(2,100)])],
    8: [(4,9,12000,150,[(3,300),(1,200),(2,80)]),
        (5,9,30000,180,[(3,600),(33,300),(2,200)])]
}

def integer(i):
    return pack('<i',i)

def string(s):
    if s.isascii():
        return integer(len(s)+1)+s.encode('ascii')+b'\0'
    data=(s+'\0').encode('utf-16le')
    return integer(-len(data)//2)+data

def text(key,s):
    return bytes(5)+string('BetterCrusher')+string(key)+string(s)

def header(d,size):
    # Template has a single export. Retain import indices and the original facility FName.
    pos=332
    table=[]
    for i in range(33):
        length=unpack_from('<i',d,pos)[0]
        end=pos+8+max(length,-2*length)
        table.append(d[pos:end])
        pos=end
    assert pos==1783
    table[15]=string(asset)+bytes(4)
    table[16]=string(package)+bytes(4)
    for key in ('/Game/AGCMC/CharacterAndItem/ItemSystem/Items/Material/Material_NobleCrystal','Material_NobleCrystal'):
        table.append(string(key)+bytes(4))
    data=bytearray(d[:52]+string(package))
    base=len(data)
    data+=d[148:332]+b''.join(table)+d[pos:]
    delta=len(data)-len(d)
    exp=2103+delta
    for i in [44,base+16,base+32,base+40,base+48,base+56,base+64,base+140,base+164,exp+36]:
        pack_into('<i',data,i,unpack_from('<i',data,i)[0]+delta)
    for i,num in [(4,35),(8,base+184),(92,35),(144,len(data)+size),(168,35)]:
        pack_into('<i',data,base+i,num)
    pack_into('<i',data,exp+28,size)
    return data

def extend(z):
    def record(branch,level,value,money,mins,items):
        key=f'{branch}_{level}'
        title={6:f'最大容量 {value/1000:g} kg',7:f'材料获取量 {value:.0%}',8:'精密破碎 · 额外损伤减半' if level==4 else '无损分离 · 无额外损伤'}[branch]
        desc=title if branch!=8 else '最大粉碎硬度 9。'+title+'。仅影响保留的宝石。'
        req=z[4306:4334] if branch==8 else z[2048:2073]
        cost=b'\0\x07'+pack('<iii',money,mins,len(items))
        for path,count in items:
            cost+=b'\0\x05'+pack('<6i',path,0,34 if path==33 else path+6,0,0,count)
        effect=pack('<ii',-branch,6)+b'\0\x03'+pack('<i' if branch==8 else '<f',value)
        return (bytes.fromhex('800f08')+integer(level)+text(key+'s',title)+text(key+'d',desc)
                +req+cost+effect)
    output=bytearray(z)
    for branch,start,end,original in [(8,3457,4414,4),(7,2377,3296,3),(6,804,2153,4)]:
        assert z[start:start+4]==integer(original)
        output[start:start+4]=integer(6)
        output[end:end]=b''.join(record(branch,*p) for p in prices[branch])
    return output

def build(game):
    manifest=game.parent.parent/'appmanifest_3797790.acf'
    if not re.search(r'"buildid"\s+"27480323"',manifest.read_text('utf8'),re.I):
        raise RuntimeError('Expected Steam build 27480323')
    def run(*args):
        subprocess.run([tool,*args],check=True)
    paks=game/'GCMC/Content/Paks'
    out=work/'payload/GCMC/Content/Paks'
    out.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=work) as tmp:
        tmp=Path(tmp)
        def extract(source,destination,key):
            run('to-legacy',source,destination,'--no-shaders','--no-script-objects','--version','UE5_7','-f',key)
        extract(paks,tmp/'src','HouseUpgradeUnit_粉碎机')
        src=next((tmp/'src').rglob('HouseUpgradeUnit_粉碎机.uasset'))
        d=src.read_bytes()
        z=src.with_suffix('.uexp').read_bytes()
        if (hashlib.sha256(d).hexdigest()!='721cca5b850efd4a3c6f1eb3aa876e534f0ee160c0998b6813f88593edc0fe79' or
            hashlib.sha256(z).hexdigest()!='cf3b0ac78c92b7d0e455b5a124d3d9ad8187412806921c67ae43d7dd66718298'):
            raise RuntimeError('Unsupported crusher template')
        data=extend(z)
        rel=src.relative_to(tmp/'src').with_name(asset+'.uasset')
        dst=tmp/'gen'/rel
        dst.parent.mkdir(exist_ok=True,parents=True)
        dst.write_bytes(header(d,len(data)-4))
        dst.with_suffix('.uexp').write_bytes(data)
        target=tmp/'test/BetterCrusher_P.utoc'
        target.parent.mkdir()
        run('to-zen',tmp/'gen',target,'--version','UE5_7','-f','BetterCrusher')
        run('verify',target)
        for file in paks.glob('*.u*'):
            if file.stem in ('global','GCMC-Windows'):
                shutil.copyfile(file,target.parent/file.name)
        extract(target.parent,tmp/'check','BetterCrusher')
        back=tmp/'check'/rel
        assert back.with_suffix('.uexp').read_bytes()==data and b'Material_NobleCrystal' in back.read_bytes()
        for suffix in ('.pak','.utoc','.ucas'):
            shutil.copyfile(target.with_suffix(suffix),out/target.with_suffix(suffix).name)
        print('OK independent BetterCrusher IoStore roundtrip')

if __name__=='__main__':
    build(Path(sys.argv[1]))
