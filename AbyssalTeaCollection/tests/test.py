import sys, tempfile, zipfile
from pathlib import Path
from lupa.lua54 import LuaRuntime
root=Path(__file__).resolve().parents[1]
LuaRuntime().execute(Path('tests/compat.lua').read_text('utf8'))
LuaRuntime().execute(Path('tests/catalysis.lua').read_text('utf8'))
lua=LuaRuntime(unpack_returned_tuples=True)
for key,label in [('Insight','茗百道·杨枝甘露'),('Purification','茗百道·伯牙绝弦'),('Polish','茗百道·芋泥麻薯牛乳茶'),('Catalysis','茗百道·四季春')]:
    tea=next((root/'.work/generated-teas').rglob('Indulgence_AbyssalTea_'+key+'.uexp')).read_bytes()
    assert label.encode('utf-16le') in tea and int.from_bytes(tea[-25:-21],'little')==5000, label
    record=next((root/'.work/generated-teas').rglob('StoryVar_AbyssalTea_'+key+'.uexp')).read_bytes()
    assert (label+'服用日').encode('utf-16le') in record, label
for p in root.glob("src/**/*.lua"):
    lua.compile(p.read_text('utf-8'),name=p.name)
with tempfile.TemporaryDirectory(dir=".work") as tmp:
    lua.globals().tmpFile=str(Path(tmp)/'test.ini')
    lua.execute(Path('tests/behavior.lua').read_text(encoding='utf-8'))
with zipfile.ZipFile(sys.argv[1] if len(sys.argv)>1 else '.work/payload.zip') as z:
    assert not z.testzip()
    for file in root.glob('src/AbyssalTeaCollection/**/*'):
        if file.is_file():
            assert z.read("GCMC/Binaries/Win64/ue4ss/Mods/"+file.relative_to(root/'src').as_posix())==file.read_bytes()
    assert len([x for x in z.namelist() if '/Paks/' in x])==3
    assert not any('local.ini' in f or 'BaseMod' in f or 'OreLens' in f for f in z.namelist())
print('OK payload and Lua syntax')
