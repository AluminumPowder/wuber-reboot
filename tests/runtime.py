"""The offline client uses PUC Lua 5.1 through Lupa. Run from the repo root."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

def load():
    lua = LuaRuntime(register_eval=False,register_builtins=False, unpack_returned_tuples=True)
    lua.execute("W = {}; os.setlocale('C'); python=nil")
    lua.execute(Path('tests/client.lua').read_text(encoding='utf8'))
    for line in Path("WuberReboot/WuberReboot.toc").read_text().splitlines():
        if not line.endswith('.lua'): continue
        p=Path('WuberReboot')/line
        assert p.is_file(), p
        lua.execute('assert(loadfile("'+p.as_posix()+'"))("WuberReboot", W)')
    return lua

if __name__=='__main__':
    lua=load()
    print(lua.eval('#W.PLACES'),lua.eval('W.SearchPlaces("brm")[1].name'))
