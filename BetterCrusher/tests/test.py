from pathlib import Path
import sys, zipfile
from lupa import LuaRuntime
sys.path.insert(0,str(Path('scripts').resolve()))
from assets import prices

LuaRuntime().execute(Path('tests/compat.lua').read_text('utf8'))
lua=LuaRuntime(unpack_returned_tuples=True)
for p in Path('src').rglob('*.lua'):
    lua.compile(p.read_text('utf8'),name=str(p))
lua.execute(Path('tests/behavior.lua').read_text('utf8'))
levels=[row for branch in prices.values() for row in branch]
assert len(levels)==6 and sum(x[2] for x in levels)==89700 and all(x[3]==120 for x in levels)
assert [[x[1] for x in branch] for branch in prices.values()]==[[90000,120000],[1.2,1.5],[9,9]]
assert [sum(n for x in levels for m,n in x[4] if m==i) for i in [4,0,3,1,33,2]]==[25000,6500,2150,350,380,280]
print('OK 6 upgrades, 89700, 720 minutes, all resource totals')
if len(sys.argv)>1:
    with zipfile.ZipFile(sys.argv[1]) as z:
        assert not any('AbyssalTeaCollection' in n for n in z.namelist())
        for p in Path('src/BetterCrusher').rglob('*'):
            if p.is_file():
                assert p.read_bytes()==z.read('GCMC/Binaries/Win64/ue4ss/Mods/'+p.relative_to('src').as_posix())
        assert sum('BetterCrusher_P.' in n for n in z.namelist())==3
print('OK Lua scripts and payload')
