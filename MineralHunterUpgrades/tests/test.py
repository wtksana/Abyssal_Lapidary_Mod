from pathlib import Path
import sys, zipfile
from lupa import LuaRuntime
sys.path.insert(0,str(Path('scripts').resolve()))


LuaRuntime().execute(Path('tests/compat.lua').read_text('utf8'))
lua=LuaRuntime(unpack_returned_tuples=True)
for p in Path('src').rglob('*.lua'):
    lua.compile(p.read_text('utf8'),name=str(p))
lua.execute(Path('tests/behavior.lua').read_text('utf8'))
lua.execute(Path('tests/contracts.lua').read_text('utf8'))
if len(sys.argv)>1:
    with zipfile.ZipFile(sys.argv[1]) as z:
        assert not any('AbyssalTeaCollection' in n for n in z.namelist())
        for p in Path('src/MineralHunterUpgrades').rglob('*'):
            if p.is_file():
                assert p.read_bytes()==z.read('GCMC/Binaries/Win64/ue4ss/Mods/'+p.relative_to('src').as_posix())
        assert sum('MineralHunterUpgrades_P.' in n for n in z.namelist())==3
print('OK Lua scripts and payload')
