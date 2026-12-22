"""Generate the six Bob stages behind the selectable kitten portraits."""
from pathlib import Path
import subprocess
import tempfile

base = Path(__file__).parent
_, lighting = (base / "tabby.pipe").read_text().split('light("area"', 1)
lighting = 'light("area"' + lighting.split("camera(")[0]
island = (base / "island.pipe").read_text()
accents = ["#52e3d0", "#4db7ff", "#ff8246", "#e55498", "#9173ff", "#ffbe38"]
with tempfile.TemporaryDirectory() as temp:
    for i, accent in enumerate(accents):
        scene = island.replace("#52e3d0", accent) + "\n" + lighting
        scene += """camera((0,-8.7,1.88),(0,0,-0.04),fov=21)
render(size=(480,320),spp=48,bounces=5,ground=false,transparent=true,bloom=0)
"""
        path = Path(temp) / "stage.pipe"
        path.write_text(scene)
        subprocess.run([".bob/dist/bob-linux-x86_64","eval","--render",f"output/stage_{i}.png",str(path)],check=True)
