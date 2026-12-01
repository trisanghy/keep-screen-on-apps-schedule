"""Validate and publish new native captures without modifying an existing release."""
from pathlib import Path
from PIL import Image
import shutil
import sys
root=Path.cwd()
captures=Path(sys.argv[1])
details=Path(sys.argv[2])
destination=root/"docs"/"screenshots"/"v2.0.0"
destination.mkdir(parents=True,exist_ok=True)
mapping={}
for tab in ("screen","schedule","settings"):
    for layout,old in (("wide",f"01-wide-{tab}.png"),("compact",f"win32-{tab}.png")):
        name=f"stable-2.0.0-windows-{layout}-{tab}.png"
        mapping[old]=(captures/name,name)
for old,new in (("12-picker-list.png","app-picker"),("01-power-editor.png","power-editor"),("29-light-screen.png","light-screen")):
    mapping[old]=(details/old,f"stable-2.0.0-windows-{new}.png")
for old,(path,name) in mapping.items():
    with Image.open(path) as im:
        rgb=im.convert("RGB")
        if "wide" in name and (rgb.width<1180 or rgb.height<710):
            raise RuntimeError(f"Not a wide capture: {path}, {rgb.size}")
        # The authentic project icon has a distinctive cyan AND saturated purple
        # logo in the header. The generic system icon has no purple pixels.
        px=list(rgb.crop((0,0,min(95,rgb.width),min(95,rgb.height))).getdata())
        cyan=sum(b>130 and g>130 and r+40<min(b,g) for r,g,b in px)
        purple=sum(b>180 and r>70 and g+40<min(r,b) for r,g,b in px)
        if cyan<25 or purple<12:
            raise RuntimeError(f"Brand icon not verified: {path}, cyan={cyan}, purple={purple}")
    shutil.copyfile(path,destination/name)
    print("Verified",name,rgb.size,cyan,purple)
base="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/"
for doc in ("README.md","docs/i18n/README.en.md","docs/i18n/README.zh.md"):
    path=root/doc
    text=path.read_text(encoding="utf-8")
    prefix="docs/screenshots/v2.0.0/" if doc=="README.md" else "../screenshots/v2.0.0/"
    for old,(_,new) in mapping.items():
        text=text.replace(base+old,prefix+new)
    path.write_text(text,encoding="utf-8")
print("Updated all README screenshot references.")
