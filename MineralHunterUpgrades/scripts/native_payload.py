"""Generate a fixed allowlist and a single Windows LZMS resource from the release payload."""
import ctypes as c
from hashlib import sha256
from pathlib import Path
import re
import zipfile

stage = Path('.work/native')
base = 'GCMC/Binaries/Win64/'
mod = base + 'ue4ss/Mods/MineralHunterUpgrades/'
pack = 'GCMC/Content/Paks/MineralHunterUpgrades_P.'
required = {base + p for p in ['dwmapi.dll', 'ue4ss/UE4SS.dll', 'ue4ss/LICENSE',
                               'ue4ss/Mods/mods.txt', 'ue4ss/UE4SS-settings.ini']}
required.update(pack + ext for ext in ('pak', 'utoc', 'ucas'))
required.update((mod + 'enabled.txt', mod + 'Scripts/main.lua'))
official = {
    base+'ue4ss/UE4SS.dll': '3843D81A8280096B0DE3C750EEBF15507E374C250DC551CBF07E7BE7ACC1E2BA',
    base+'dwmapi.dll': '21FAFB3E49958E2B16721D57D5C1AF3EFCAAAE6D91A430BB6124A67E80F5FB42'
}

def digest(data):
    return sha256(data).hexdigest().upper()

def compress(data):
    api = c.WinDLL('cabinet.dll', use_last_error=True)
    ptr, size = c.c_void_p, c.c_size_t
    api.CreateCompressor.argtypes = [c.c_uint32, ptr, c.POINTER(ptr)]
    api.Compress.argtypes = [ptr, ptr, size, ptr, size, c.POINTER(size)]
    api.CloseCompressor.argtypes = [ptr]
    handle, n = ptr(), size()
    if not api.CreateCompressor(5, None, c.byref(handle)):  # COMPRESS_ALGORITHM_LZMS
        raise c.WinError(c.get_last_error())
    try:
        api.Compress(handle, data, len(data), None, 0, c.byref(n))
        if c.get_last_error() != 122 or not n.value:
            raise c.WinError(c.get_last_error())
        out = c.create_string_buffer(n.value)
        if not api.Compress(handle, data, len(data), out, n.value, c.byref(n)):
            raise c.WinError(c.get_last_error())
        return out.raw[:n.value]
    finally:
        api.CloseCompressor(handle)

rows = []
blocks = []
with zipfile.ZipFile(stage/'payload.zip') as z:
    names = z.namelist()
    if not required.issubset(names) or len(set(n.lower() for n in names)) != len(names):
        raise ValueError('missing or duplicate payload files')
    for name in sorted(names):
        if name not in required and not re.fullmatch(mod + r'Scripts/(?:[\w-]+/)*[\w-]+\.lua', name, re.ASCII):
            raise ValueError(name)
        data = z.read(name)
        if name in official and digest(data) != official[name]:
            raise ValueError('unexpected loader: ' + name)
        rows.append(f'    {{"{name}", {len(data)}, "{digest(data)}"}},')
        blocks.append(data)
raw = b''.join(blocks)
packed = compress(raw)
(stage/'payload.lzms').write_bytes(packed)
(stage/'payload.hpp').write_text(
    'constexpr Entry entries[] = {\n' + '\n'.join(rows) + '\n};\n'
    f'constexpr size_t rawSize = {len(raw)};\n'
    f'constexpr auto packedHash = "{digest(packed)}";\n', encoding='ascii')
print(f'{len(rows)} files: {len(raw)} -> {len(packed)} bytes')
