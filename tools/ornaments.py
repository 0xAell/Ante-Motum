"""Build the optional head and room meshes from the five original Meshy GLBs.

Run from the project root with Blender 5.3.1, passing the folder after --.
The checked-in Luau data is the only input used by a place build.
"""
import base64
import hashlib
import json
from pathlib import Path
import struct
import sys

import bmesh
import bpy
import numpy as np


# The masks look along -Z in the eye joint. The two reliefs face +Z on the wall.
MODELS = {
    "PrismMask": ("prism", 790, (-1.01, .916, -.922), (0, .088, -.046)),
    "JackalMask": ("jackal", 840, (-.973, .937, -.867), (0, .12, -.079)),
    "Hourglass": ("hourglass", 574, (2.16, 1.68, 2.16), (0, 0, 0)),
    "Swift": ("swift", 490, (3.9, 3.26, 1.76), (0, 0, 0)),
    "Scarab": ("scarab", 800, (3.44, 2.60, 2.03), (0, 0, 0)),
}
SOURCES = {
    "prism": "5a068cdd1eccce544e943ba645bf6a9e61ab24016935ac13ccfff9206b5fb1c4",
    "jackal": "3f876c6f4fb795ef8174151878134b0c90d65c114bfaece016eaee4cee2a80c0",
    "hourglass": "699c69bde4aebbf383350d3da03339e85bfa3ec2034289ea1417ad300af84f00",
    "swift": "3c9a3e5bfaf2fcbd0a83cdc942a157076081effe5e0e1a123295da868bd5d588",
    "scarab": "56ca135eb15095fefcde52ee0d62b428b9974ff23a17059e11ec3b99b0b2a005",
}
PALETTE = [
    (23, 11, 22), (91, 4, 18), (164, 7, 25), (223, 11, 27), (251, 28, 35), (255, 56, 54),
    (15, 40, 56), (15, 91, 125), (21, 156, 193), (75, 209, 233), (174, 244, 255),
    (71, 34, 11), (159, 65, 9), (220, 109, 8), (255, 172, 29), (255, 223, 106), (255, 247, 203),
]


def read(root, name):
    data = (root / (name + ".glb")).read_bytes()
    if hashlib.sha256(data).hexdigest() != SOURCES[name]:
        raise ValueError(f"Expected original {name} GLB for the model-specific projection")
    length, = struct.unpack_from("<I", data, 12)
    doc = json.loads(data[20:20+length])
    primitive = doc["meshes"][0]["primitives"][0]

    def accessor(i, width):
        desc = doc["accessors"][i]
        view = doc["bufferViews"][desc["bufferView"]]
        offset = 28 + length + view.get("byteOffset", 0) + desc.get("byteOffset", 0)
        dtype = {5123: "<u2", 5125: "<u4", 5126: "<f4"}[desc["componentType"]]
        return np.frombuffer(data, dtype, desc["count"] * width, offset).reshape(-1, 3)

    return accessor(primitive["attributes"]["POSITION"], 3).astype(float), accessor(primitive["indices"], 1)


def depth_shell(name, points, faces):
    # Bake the two reliefs seen from the front and back. This removes
    # internal/overlapping triangles in the generated sheets. Small details
    # like the insect's feet retain a minimum thickness after quantization.
    size = 165
    x, y = np.mgrid[-0.51:0.51:size*1j, -0.51:0.51:size*1j]
    lo, hi = np.full_like(x, 1), np.full_like(x, -1)
    for a, b, c in points[faces]:
        v, w = b - a, c - a
        det = v[0]*w[1] - v[1]*w[0]
        if abs(det) < 1e-10:
            continue
        bounds = np.array([a, b, c])[:, :2]
        i, j = ((bounds.min(0) + .51) * (size-1) / 1.02).astype(int)
        m, n = ((bounds.max(0) + .51) * (size-1) / 1.02).astype(int) + 2
        region = np.s_[i:m, j:n]
        dx, dy = x[region] - a[0], y[region] - a[1]
        u, t = (dx*w[1] - dy*w[0])/det, (dy*v[0] - dx*v[1])/det
        inside = (u >= 0) & (t >= 0) & (u+t <= 1)
        z = a[2] + v[2]*u + w[2]*t
        np.maximum(hi[region], z, out=hi[region], where=inside)
        np.minimum(lo[region], z, out=lo[region], where=inside)

    radius = .014 if name in ("swift", "scarab") else .021
    mid = (hi + lo)/2
    mask = hi >= lo
    hi[mask] = np.maximum(hi, mid + radius)[mask]
    lo[mask] = np.minimum(lo, mid - radius)[mask]
    if name in ("prism", "jackal"):
        # Fit a solid occipital shell behind the open mask.
        skull = 1 - (x/.235)**2 - ((y+.117)/.315)**2
        curve = np.sqrt(np.maximum(0, skull))
        lo = np.where(skull > 0, np.minimum(lo,-.02-.28*curve), lo)
        hi = np.where(skull > 0, np.maximum(hi,-.02+.185*curve), hi)
    if name == "prism":
        # Retain the brow of the crown and seat three new fins above it.
        cap = y > .225 - .73*x*x
        lo[cap], hi[cap] = 1, -1
    # Mirror the two sides and close one-cell pinholes before stitching.
    hi = np.maximum(hi, hi[::-1])
    lo = np.minimum(lo, lo[::-1])
    for _ in range(2):
        a = np.stack([np.roll(hi, d, axis) for d in (-1,1) for axis in (0,1)])
        b = np.stack([np.roll(lo, d, axis) for d in (-1,1) for axis in (0,1)])
        mask = (a >= b).sum(axis=0) >= 3
        hi = np.where(mask, np.maximum(hi, np.median(a,axis=0)),hi)
        lo = np.where(mask, np.minimum(lo, np.median(b,axis=0)),lo)
    inside = hi >= lo
    # Cells meeting only at a corner would share a non-manifold edge.
    cells = inside[:-1,:-1] & inside[1:,:-1] & inside[1:,1:] & inside[:-1,1:]
    for _ in range(10):
        a, b, c, d = cells[:-1,:-1], cells[1:,:-1], cells[1:,1:], cells[:-1,1:]
        corners = (a & c & ~b & ~d) | (b & d & ~a & ~c)
        if not corners.any():
            break
        a[corners] = b[corners] = c[corners] = d[corners] = False
    cells = np.pad(cells, ((0,1),(0,1)))
    layer = size*size
    verts = np.vstack([np.column_stack((x.ravel(),y.ravel(),q.ravel())) for q in (hi,lo)])
    index = np.arange(layer).reshape(x.shape)
    quads = []
    for step in (0,layer):
        v = index[cells] + step
        q = np.column_stack((v,v+size,v+size+1,v+1))
        quads.append(q if step == 0 else q[:,::-1])
    for axis, shift, first, last in [(1,1,0,size),(0,-1,size,size+1),
                                      (1,-1,size+1,1),(0,1,1,0)]:
        v = index[cells & ~np.roll(cells,shift,axis)]
        quads.append(np.column_stack((v+last,v+first,v+first+layer,v+last+layer)))
    used, mapped = np.unique(np.vstack(quads), return_inverse=True)
    return verts[used], mapped.reshape(-1,4)


def simplify(name, points, faces, count):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points.tolist(), [], faces.tolist())
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    if name == "hourglass":
        mesh.remesh_voxel_size = .005
        mesh.use_remesh_preserve_volume = True
        bpy.ops.object.voxel_remesh()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    # Drop disconnected slivers before spending the triangle budget.
    unseen, remove = set(bm.verts), []
    while unseen:
        queue = [unseen.pop()]
        for v in queue:
            for edge in v.link_edges:
                other = edge.other_vert(v)
                if other in unseen:
                    queue.append(other)
                    unseen.remove(other)
        if len(queue) < 120:
            remove.extend(queue)
    bmesh.ops.delete(bm, geom=remove, context="VERTS")
    bmesh.ops.smooth_vert(bm, verts=bm.verts[:], factor=.62,
                          use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    mod = obj.modifiers.new("Facets", "DECIMATE")
    mod.ratio = count / len(mesh.polygons)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.verts.index_update()
    p = np.array([tuple(v.co) for v in bm.verts])
    f = np.array([[v.index for v in face.verts] for face in bm.faces])
    if not all(e.is_manifold and e.is_contiguous for e in bm.edges) or bm.calc_volume(signed=True) <= 0:
        raise ValueError(f"Broken surface in {name}")
    print(f"{name}: {len(p)} vertices and {len(f)} faces")
    bm.free()
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.meshes.remove(mesh)
    return p, f


def fins(points, faces):
    # Three separate points read from a distance and match the Prism's fan.
    # Each ridge has a short cyan inlay below the black tip.
    add, tri = [], []
    for side in (-1, 0, 1):
        start = len(points) + len(add)
        base = np.array([side * .158, .106, .051 if side else .127])
        peak = np.array([side * .317, .408 if side else .511, -.019])
        for t, width in ((0, 1), (.56, .66), (.72, .54)):
            right = np.array([.077, -.03 * side, 0]) * width
            front = np.array([0, 0, .126]) * width
            center = base + (peak-base) * t
            add.extend((center + right, center + front, center - right, center - front))
        add.append(peak)
        for i in range(4):
            a, b = start + i, start + (i+1) % 4
            for _ in range(2):
                tri.extend(((a,b+4,b), (a,a+4,b+4)))
                a, b = a+4, b+4
            tri.append((a,start+12,b))
        tri.extend(((start,start+1,start+2), (start,start+2,start+3)))
    return np.vstack((points,add)), np.vstack((faces,tri))


def color(name, center, normal):
    x, y, z = center
    x = abs(x)
    light = normal @ [-.41, .78, .45]
    shade = int(np.clip(np.floor(2.5 + 2.1 * light), 0, 4))
    if name == "swift":
        return 6 + shade if x > .073 else 6 + shade // 2
    if name == "scarab":
        if x < .118 and -.12 < y < .065:
            return 11 + shade // 2
        return 11 + shade
    if name == "hourglass":
        if abs(y) > .42:
            return 11 + shade
        if x*x + z*z < .085**2:
            return 14 + shade // 2
        return 12 + int(light > .36)*2
    prism = name == "prism"
    eye = y - (.41*x - .125 if prism else .56*x - .276)
    if z > .072 and .04 < x < .219 and -.032 < eye < .039:
        return 0
    if not prism and (y > .21 and z > -.03 or y < -.305 and z > .278):
        return 0 if light < .55 else 1
    return 1 + shade


def bake(root, destination):
    lines = ["-- Generated by tools/ornaments.py. Optional role masks, seal and door reliefs.",
             "return {", "\tpalette = {"]
    lines.extend(f"\t\tColor3.fromRGB({r}, {g}, {b})," for r, g, b in PALETTE)
    lines.extend(["\t},", "\tmeshes = {"])
    for label, (name, target, scale, offset) in MODELS.items():
        points, faces = read(root, name)
        if name != "hourglass":
            points, faces = depth_shell(name, points, faces)
        points, faces = simplify(name, points, faces, target)
        base_faces = len(faces)
        if name == "prism":
            points, faces = fins(points, faces)
        mapped = np.round(points * scale + offset, 4)
        a, b, c = mapped[faces].transpose(1, 0, 2)
        normals = np.cross(b-a, c-a)
        lengths = np.linalg.norm(normals, axis=1)
        if lengths.min() < 1e-7 or np.abs(mapped).max() >= 3.27:
            raise ValueError(f"Invalid quantized geometry in {name}")
        normals *= np.sign(scale) / lengths[:, None]
        packed = bytearray(struct.pack("<H", len(mapped)))
        packed.extend(np.rint(mapped * 10000).astype("<i2").tobytes())
        centers = points[faces].mean(1)
        for i, (tri, center, normal) in enumerate(zip(faces, centers, normals)):
            tint = color(name, center, normal)
            if i >= base_faces:
                panel = (i-base_faces) % 22
                stripe = panel < 20 and panel % 5 in (2, 3)
                tint = (10 if normal[0] > 0 else 9) if stripe else (6 if normal[0] < 0 else 0)
            packed.extend(struct.pack("<HHHB", *tri, tint))
        lines.append(f'\t\t{label} = "{base64.b64encode(packed).decode()}",')
    lines.extend(["\t},", "}"])
    destination.write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    bake(Path(args[0]), Path(args[1] if len(args) > 1 else "src/client/OrnamentData.luau"))
