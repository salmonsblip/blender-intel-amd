"""Run with factory startup in a separate Blender process. No preferences are saved."""
import os
import time
from pathlib import Path
import bpy
import numpy as np

out = Path(__file__).resolve().parent / "logs"
prefs = bpy.context.preferences.addons["cycles"].preferences
prefs.compute_device_type = "METAL"
prefs.refresh_devices()
amd = [d for d in prefs.devices if d.type == "METAL" and
       any(x in d.name.lower() for x in ("amd", "radeon"))]
if not amd:
    raise RuntimeError("No compatible Radeon found")
target = amd[int(os.environ.get("AMD_INDEX", "0"))]
for d in prefs.devices:
    d.use = d.id == target.id
print("SELECTED", target.name, target.id, flush=True)
s = bpy.context.scene
s.render.engine = "CYCLES"
s.render.resolution_x = s.render.resolution_y = 128
s.render.resolution_percentage = 100
s.render.image_settings.file_format = "PNG"
s.render.image_settings.color_mode = "RGB"
s.cycles.samples = 16
s.cycles.seed = 7
s.cycles.use_adaptive_sampling = False
s.cycles.use_denoising = False
s.cycles.use_light_tree = False
# Exercise actual image uploads as well as intersection and shading.
mat = bpy.data.materials.new("AMD test")
mat.use_nodes = True
nodes = mat.node_tree.nodes
tex = nodes.new("ShaderNodeTexImage")
tex.image = bpy.data.images.new("Test map", 8, 8)
tex.image.pixels[:] = [0.85, 0.32, 0.12, 1.0] * 64
tex.image.update()
mat.node_tree.links.new(tex.outputs["Color"], nodes.get("Principled BSDF").inputs["Base Color"])
cube = bpy.data.objects["Cube"]
cube.data.materials.clear()
cube.data.materials.append(mat)

def render(device):
    s.cycles.device = device
    s.render.filepath = str(out / (device + ".png"))
    start = time.perf_counter()
    if "FINISHED" not in bpy.ops.render.render(write_still=True):
        raise RuntimeError(device + " render failed")
    print("RENDER_TIME", device, f"{time.perf_counter() - start:.3f}", "seconds", flush=True)
    image = bpy.data.images.load(s.render.filepath, check_existing=False)
    rgb = np.array(image.pixels[:]).reshape(128, 128, 4)[:, :, :3]
    if not np.isfinite(rgb).all() or rgb.std() < 0.01:
        raise RuntimeError("Empty or invalid " + device + " output")
    return rgb

cpu = render("CPU")
gpu = render("GPU")
err = np.abs(cpu - gpu)
if err.mean() > 0.025 or np.quantile(err, 0.99) > 0.14:
    raise RuntimeError(f"Image mismatch {err.mean()=}, p99={np.quantile(err, 0.99)}")
print("IMAGE_OK", target.name, "MAE", err.mean(), flush=True)
