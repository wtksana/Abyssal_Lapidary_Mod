"""Clone the hunter config at an independent package path for per-save overrides."""
from pathlib import Path
import hashlib, subprocess, sys, tempfile, shutil

root = Path(__file__).resolve().parents[1]
work = root/'.work'
tool = root.parent/'.work/tools/retoc.exe'
asset = 'DA_MHU_ContractsConfig'
original = 'DA_MineralHunterConfig'
assert len(asset)==len(original)

def build(game):
    def run(*args):
        subprocess.run([tool,*args],check=True)
    paks=game/'GCMC/Content/Paks'
    out=work/'payload/GCMC/Content/Paks'
    out.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=work) as tmp:
        tmp=Path(tmp)
        def extract(source,destination,key):
            run('to-legacy',source,destination,'--no-shaders','--no-script-objects','--version','UE5_7','-f',key)
        extract(paks,tmp/'src','DA_MineralHunterConfig')
        src=next((tmp/'src').rglob('DA_MineralHunterConfig.uasset'))
        d=src.read_bytes()
        z=src.with_suffix('.uexp').read_bytes()
        if (hashlib.sha256(d).hexdigest()!='853c001ebdce12fc883e2280888da23b999c4f00c015b570720f0cb18ea6b3ee' or
            hashlib.sha256(z).hexdigest()!='ecb328d395706d0835cd2a1da981eff135dcf164004fa219486813fdb3ee2ef9'):
            raise RuntimeError('Unsupported hunter template')
        data=z
        rel=src.relative_to(tmp/'src').with_name(asset+'.uasset')
        dst=tmp/'gen'/rel
        dst.parent.mkdir(exist_ok=True,parents=True)
        dst.write_bytes(d.replace(original.encode(),asset.encode(),3))
        dst.with_suffix('.uexp').write_bytes(data)
        target=tmp/'test/MineralHunterUpgrades_P.utoc'
        target.parent.mkdir()
        run('to-zen',tmp/'gen',target,'--version','UE5_7','-f',asset)
        run('verify',target)
        for file in paks.glob('*.u*'):
            if file.stem in ('global','GCMC-Windows'):
                shutil.copyfile(file,target.parent/file.name)
        extract(target.parent,tmp/'check',asset)
        back=tmp/'check'/rel
        assert back.with_suffix('.uexp').read_bytes()==data and asset.encode() in back.read_bytes() and b"PDA_MineralHunterConfig" in back.read_bytes()
        for suffix in ('.pak','.utoc','.ucas'):
            shutil.copyfile(target.with_suffix(suffix),out/target.with_suffix(suffix).name)
        print('OK independent MineralHunterUpgrades IoStore roundtrip')

if __name__=='__main__':
    build(Path(sys.argv[1]))
