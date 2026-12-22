"""Generate the six campaign portraits from the same Bob geometry as the tiles."""
from pathlib import Path
import subprocess
import tempfile

base = Path(__file__).parent
body, lighting = (base / "tabby.pipe").read_text().split('light("area"', 1)
lighting = 'light("area"' + lighting.split("camera(")[0]
island = (base / "island.pipe").read_text()
styles = [
    ("#fa8b29","#b74612","#52e3d0",
     'leaves = join([oval(s*0.105,0,0.99,0.1,0.085,0.235) | rot(0,s*42,0,origin=(s*0.105,0,0.99)) for s in (-1,1)]) | jewel()'),
    ("#b5d7ff","#506fbb","#4db7ff",
     'star = gem(0,-0.28,0.90,0.29) | brass()'),
    ("#784837","#392231","#ff8246",
     'band = torus(0.42,0.072,axis=z,at=(0,0,0.72)) | brass()'),
    ("#f4b1d2","#cd5187","#e55498",
     'bow = join([oval(s*0.16,-0.3,0.9,0.19,0.085,0.145) for s in (-1,1)]) | jewel()\nknot = oval(0,-0.39,0.91,0.096,0.08,0.1) | brass()'),
    ("#9481d4","#453278","#9173ff",
     'hat = tube([(0,0,0.72),(-0.06,0,1.08),(0.16,0,1.32)],[0.37,0.16,0.035],segs=40) | jewel()\nbead = oval(0.16,0,1.32,0.10,0.10,0.10) | brass()'),
    ("#383450","#1d182d","#ffbe38",
     'crown = cyl(0.37,0.25,z0=0.73) | brass()\ntips = join([gem(x,-0.12,1.02,0.21) for x in (-0.245,0,0.245)]) | brass()'),
]
with tempfile.TemporaryDirectory() as temp:
    for i, (coat, marks, accent, charm) in enumerate(styles):
        scene = body.replace("#fa8b29",coat).replace("#b74612",marks)
        scene += island.replace("#52e3d0",accent) + charm + "\n" + lighting
        scene += """camera((0,-8.7,1.88),(0,0,-0.04),fov=21)
render(size=(480,320),spp=48,bounces=5,ground=false,transparent=true,bloom=0)
"""
        path = Path(temp) / "stage.pipe"
        path.write_text(scene)
        subprocess.run([".bob/dist/bob-linux-x86_64","eval","--render",f"output/stage_{i}.png",str(path)],check=True)
