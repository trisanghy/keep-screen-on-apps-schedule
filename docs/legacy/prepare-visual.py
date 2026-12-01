"""Run the existing Windows visual suite on the actual legacy source copy."""
from pathlib import Path
source=Path('test/visual/prepare-windows.py').read_text(encoding='utf-8')
old="root/'apps/windows'"
if source.count(old)!=1:
    raise RuntimeError("Unexpected visual preparation source")
exec(compile(source.replace(old,"root/'legacy-work'"),"legacy-visual-prepare","exec"))
