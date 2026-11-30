# Generate native icon formats from the single SVG source.
from pathlib import Path
import cairosvg, io
from PIL import Image
root=Path(__file__).resolve().parents[1]
p=root/'assets'
png=cairosvg.svg2png(url=str(p/'icon.svg'),output_width=1024,output_height=1024)
(p/'icon.png').write_bytes(png)
im=Image.open(io.BytesIO(png))
im.save(p/'icon.ico',sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
im.save(p/'icon.icns')
