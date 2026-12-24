import sys, tempfile, zipfile
from pathlib import Path
from lupa.lua54 import LuaRuntime
root=Path(__file__).resolve().parents[1]
lua=LuaRuntime(unpack_returned_tuples=True)
tea=next((root/'.work/generated').rglob('Indulgence_AbyssalInsight.uexp')).read_bytes()
assert int.from_bytes(tea[-25:-21],'little')==3000, '明眸茶资源基础价应为 3000'
for p in root.glob("src/**/*.lua"):
    lua.compile(p.read_text('utf-8'),name=p.name)
with tempfile.TemporaryDirectory(dir=".work") as tmp:
    lua.globals().tmpFile=str(Path(tmp)/'test.ini')
    lua.execute(Path('tests/behavior.lua').read_text(encoding='utf-8'))
with zipfile.ZipFile('.work/payload.zip') as z:
    assert not z.testzip()
    for file in root.glob('src/AbyssalInsight/**/*'):
        if file.is_file():
            assert z.read("GCMC/Binaries/Win64/ue4ss/Mods/"+file.relative_to(root/'src').as_posix())==file.read_bytes()
    assert len([x for x in z.namelist() if '/Paks/' in x])==3
    assert not any('local.ini' in f or 'BaseMod' in f or 'OreLens' in f for f in z.namelist())
print('OK payload and Lua syntax')
