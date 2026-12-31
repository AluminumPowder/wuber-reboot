"""Build the installable addon and rerun tests and captures on a fresh extraction."""
import hashlib, shutil, subprocess, sys, tempfile, zipfile
from pathlib import Path
out=Path(sys.argv[1] if len(sys.argv)>1 else "build").resolve()
out.mkdir(parents=True,exist_ok=True)
target=out/"WuberReboot-1.0.1.zip"
addon=Path("WuberReboot")
files=sorted(p for p in addon.rglob("*") if p.is_file())
assert len(files)==18
with zipfile.ZipFile(target,"w") as z:
    for p in files:
        assert p.suffix in (".lua",".toc",".md",".tga") or p.name in ("LICENSE","NOTICE","Bindings.xml")
        info=zipfile.ZipInfo(p.as_posix(),(2026,12,31,0,0,0))
        info.create_system=3
        info.external_attr=0o100644<<16
        z.writestr(info,p.read_bytes(),compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
with tempfile.TemporaryDirectory(dir=out) as staging:
    root=Path(staging)
    with zipfile.ZipFile(target) as z:
        assert z.testzip() is None
        z.extractall(root)
    for p in files:
        assert (root/p).read_bytes()==p.read_bytes()
    shutil.copytree("tests",root/"tests",ignore=shutil.ignore_patterns("__pycache__"))
    for args in [["tests/verify.py"],["tests/capture.py",str(out)]]:
        subprocess.run([sys.executable,"-B",*args],cwd=root,check=True)
print("PASS",len(files),"files verified.",target.name,"SHA256",hashlib.sha256(target.read_bytes()).hexdigest())
