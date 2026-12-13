"""Bake the supplied Crimson Sentinel into the rigid pieces used by Art.enemy.

Run with Blender in background mode from the root of the checkout. The source
GLB stays outside the place. See docs/engineering.md for the command and checksum.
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

SOURCE = "6de6f24d57458aa4c628768bfcbc2acce2f42a8dfb718bbb080b7bb95ba1832c"
TARGET = 3950


def read(path):
    data = Path(path).read_bytes()
    if hashlib.sha256(data).hexdigest() != SOURCE:
        raise ValueError("The rest pose and cuts are specific to the supplied Crimson Sentinel GLB")
    size, = struct.unpack_from("<I", data, 12)
    gltf = json.loads(data[20:20 + size])

    def stream(key, dtype):
        view = gltf["bufferViews"][key]
        start = 28 + size + view["byteOffset"]
        return np.frombuffer(data, dtype=dtype, count=view["byteLength"] // 4, offset=start).reshape(-1, 3)

    # Texture islands split the topology. Weld exact matches before simplification.
    vertices, remap = np.unique(stream(1, "<f4"), axis=0, return_inverse=True)
    return vertices, remap.reshape(-1)[stream(0, "<u4")].astype(np.int32)


def simplify(v, f, target):
    mesh = bpy.data.meshes.new("Sentinel")
    mesh.vertices.add(len(v))
    mesh.vertices.foreach_set("co", v.astype(np.float32).ravel())
    mesh.loops.add(f.size)
    mesh.loops.foreach_set("vertex_index", f.astype(np.int32).ravel())
    mesh.polygons.add(len(f))
    mesh.polygons.foreach_set("loop_start", np.arange(0, f.size, 3, dtype=np.int32))
    mesh.update(calc_edges=True)
    obj = bpy.data.objects.new("Sentinel", mesh)
    bpy.context.collection.objects.link(obj)
    mod = obj.modifiers.new("Plane preserving collapse", 'DECIMATE')
    mod.ratio = min(1, target / len(f))
    mod.use_collapse_triangulate = True
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    small = evaluated.to_mesh()
    vs = np.array([p.co[:] for p in small.vertices])
    fs = np.array([p.vertices[:] for p in small.loop_triangles])
    evaluated.to_mesh_clear()
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.meshes.remove(mesh)
    return vs, fs


def cut(mesh, field, radius):
    """Split a welded shell on a joint. Both sides share the exact intersection.
    Cap each boundary with a short bevel and a recessed pivot on the opposite
    side of the cut. This leaves an overlap when the two pieces articulate.
    """
    v, f = mesh
    dist = field(*v.T)
    points = list(v)
    intersections = {}
    parts = [[], []]
    edges = [[], []]
    for face in f:
        positive = dist[face] > 0
        if positive.all() or not positive.any():
            parts[int(positive[0])].append(tuple(face))
            continue
        polygons = [[], []]
        for a, b in zip(face, np.roll(face, -1)):
            polygons[int(dist[a] > 0)].append(a)
            if (dist[a] > 0) == (dist[b] > 0):
                continue
            edge = (min(a, b), max(a, b))
            if edge not in intersections:
                t = dist[a] / (dist[a] - dist[b])
                intersections[edge] = len(points)
                points.append(v[a] + t * (v[b] - v[a]))
            for poly in polygons:
                poly.append(intersections[edge])
        for side, poly in enumerate(polygons):
            for k in range(2, len(poly)):
                parts[side].append((poly[0], poly[k-1], poly[k]))
            for a, b in zip(poly, poly[1:] + poly[:1]):
                if min(a, b) >= len(v):
                    edges[side].append((b, a))

    seeds = np.array([points[i] for i in intersections.values()])
    if len(seeds):
        middle = (seeds.max(axis=0) + seeds.min(axis=0)) / 2
        normal = np.array([field(*(middle + off)) - field(*(middle - off))
                           for off in np.eye(3) * 0.001])
        normal /= np.linalg.norm(normal)
    results = []
    for side, faces in enumerate(parts):
        boundary = dict(edges[side])
        while boundary:
            loop = [next(iter(boundary))]
            while True:
                tip = boundary.pop(loop[-1])
                if tip == loop[0]:
                    break
                loop.append(tip)
            ring = np.array([points[i] for i in loop])
            center = (ring.max(axis=0) + ring.min(axis=0)) / 2
            height = min(radius, np.linalg.norm(np.ptp(ring, axis=0)) / 3.0)
            axis = normal * (1 - 2 * side) * height
            hub = len(points)
            points.append(center + axis)
            points.extend(center + (ring - center) * 0.68 + axis * 0.72)
            for i, a in enumerate(loop):
                j = (i + 1) % len(loop)
                b, c, d = loop[j], hub + 1 + i, hub + 1 + j
                faces.extend([(a, b, c), (b, d, c), (c, d, hub)])
        ids, index = np.unique(np.array(faces), return_inverse=True)
        results.append((np.asarray(points)[ids], index.reshape(-1, 3)))
    return results


def basis(p, q, scale):
    a, b = np.array(p), np.array(q)
    y = a - b
    height = np.linalg.norm(y)
    y /= height
    x = np.cross(y, [0, 0, 1])
    x /= np.linalg.norm(x)
    return (a + b) / 2, np.array([x * scale, y / height, np.cross(x, y) * scale]).T


def pieces(v, f):
    # Right-handed GLTF +Z facing to Roblox -Z facing. Keep the asymmetry.
    body = v * [-1, 1, -1], f
    trunk, arms = cut(body, lambda x, y, z: abs(x) - .167 - np.maximum(
        .305 * (y - .431), .245 * (.431 - y)), .045)
    # Match the underside of the angled mask. A horizontal cut would leave
    # the point of the chin attached to the neck during a turn.
    trunk, helmet = cut(trunk, lambda x, y, z: y - .726 - .29 * z - .27 * np.minimum(z, 0), .012)
    trunk, neck = cut(trunk, lambda x, y, z: y - .668, .021)
    legs, trunk = cut(trunk, lambda x, y, z: y - .019 - .40 * abs(x), .048)
    hips, chest = cut(trunk, lambda x, y, z: y - .208, .012)
    for name, (p, tri), pivot, scale in (
        ("Pelvis", hips, (0, .043, .031), (2.37, 2.35, 2.18)),
        ("Chest", chest, (0, .402, .031), (2.37, 2.35, 2.18)),
        ("Neck", neck, (0, .654, .031), (2.20, 2.35, 2.07)),
        ("Head", helmet, (-.01, .818, .014), (2.42, 2.39, 2.10)),
    ):
        yield name, (p - pivot) * scale, tri
    for side, arm, leg, suffix in zip((-1, 1), cut(arms, lambda x, y, z: x, 0),
                                       cut(legs, lambda x, y, z: x, 0), ("L", "R")):
        def point(x, y, z):
            return (side * x, y, z)

        shoulder, elbow = point(.216, .536, .056), point(.318, .311, .082)
        wrist, thumb = point(.427, .121, .055), point(.505, -.069, .037)
        hip, knee = point(.102, .034, .034), point(.15, -.336, .026)
        ankle = point(.195, -.882, .064)
        forearm, upper = cut(arm, lambda x, y, z: y - .311 - .52 * (abs(x) - .318), .055)
        hand, forearm = cut(forearm, lambda x, y, z: y - .121 - .46 * (abs(x) - .427), .028)
        calf, thigh = cut(leg, lambda x, y, z: y + .337 - .13 * (abs(x) - .15), .056)
        foot, calf = cut(calf, lambda x, y, z: y + .802, .022)
        for name, (p, tri), a, b, length, width in (
            ("UpperArm", upper, shoulder, elbow, .64, 2.16),
            ("Forearm", forearm, elbow, wrist, .65, 2.03),
            ("Thigh", thigh, hip, knee, .93, 2.14),
            ("Shin", calf, knee, ankle, .85, 1.96),
        ):
            center, axes = basis(a, b, width)
            yield name + suffix, (p - center) @ axes * [1, length, 1], tri

        p, tri = foot
        sole = p[:, 1].min()
        # Undo the splay of the feet in the source A pose.
        shoe = (p - [side * .195, sole, .064]) * [1.87, 1.95, 1.93]
        shoe[:, 0] += side * shoe[:, 2] * .21
        shoe[:, 1] -= .132
        yield "Foot" + suffix, shoe, tri

        p, tri = hand
        _, axes = basis(wrist, thumb, 1)
        axes[:, 1] *= np.linalg.norm(np.subtract(wrist, thumb))
        fingers = (p - wrist) @ axes
        # Curl the four fingers into the palm, preserving the separate thumb.
        u, y, z = fingers.T.copy()
        t = np.maximum(0., -y - .093)
        angle = np.minimum(t * 23, 2.68)
        curl = .044 + side * u
        fingers[:, 0] = u - side * curl * (1 - np.cos(angle))
        fingers[:, 1] = y + t - curl * np.sin(angle)
        yield "Hand" + suffix, fingers * [1.74, 1.72, 1.7], tri


# The palette replaces three large texture maps. The dark slit follows the
# actual inset on the face. Use a few planes of reflected red on the body.
PALETTE = [
    (111, 4, 21), (156, 5, 24), (189, 7, 25), (220, 9, 25),
    (243, 15, 28), (254, 33, 37), (255, 57, 55), (25, 12, 21),
]
BUDGET = dict(Head=318, Neck=76, Chest=532, Pelvis=182, UpperArm=146,
              Forearm=116, Hand=304, Foot=274, Thigh=188, Shin=144)


def material(name, p, f):
    a, b, c = p[f].transpose(1, 0, 2)
    n = np.cross(b-a, c-a)
    n /= np.linalg.norm(n, axis=1)[:, None]
    shade = n @ [.39, .64, -.59] + abs(n[:, 2]) * .09
    color = np.digitize(shade, [-.8, -.46, -.13, .22, .62, .95])
    if name == "Head":
        x, y, z = ((a+b+c)/3 / [2.42, 2.39, 2.10] + [-.01, .818, .014]).T
        # The visor in the source runs from the center ridge toward one temple.
        height = y + x*.414
        visor = (x < .026) & (x > -.096) & (z < -.020) & (height > .781) & (height < .809)
        color[visor] = 7
    return color


def finish(name, p, f, budget):
    # Decimate a second time after beveling. Clear needle triangles at the
    # cuts before rounding positions to 1/10000 of a stud.
    p, f = simplify(p, f, budget)
    bm = bmesh.new()
    vertices = [bm.verts.new(v) for v in p]
    for a, b, c in f:
        bm.faces.new([vertices[a], vertices[b], vertices[c]])
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=.001)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    bm.verts.index_update()
    p = np.round(np.array([v.co[:] for v in bm.verts]), 4)
    if name.startswith("Foot"):
        # The last collapse can lift one sole by a fraction of a millimeter.
        p[:, 1] = np.round(p[:, 1] - p[:, 1].min() - .132, 4)
    f = np.array([[v.index for v in face.verts] for face in bm.faces])
    if not all(e.is_manifold and e.is_contiguous for e in bm.edges):
        raise ValueError(name + " contains a hole or inconsistent winding")
    bm.free()
    a, b, c = p[f].transpose(1, 0, 2)
    if np.any(np.linalg.norm(np.cross(b-a, c-a), axis=1) < 1.e-7):
        raise ValueError(name + " contains a degenerate triangle")
    return name, p, f, material(name, p, f)


def build(parts):
    return [finish(name, p, f, BUDGET.get(name) or BUDGET[name[:-1]]) for name, p, f in parts]


def bake(source, output):
    v, f = read(source)
    parts = list(pieces(*simplify(v, f, TARGET)))
    meshes = build(parts)
    lines = [
        "-- Generated by tools/sentinel.py. Quantized local coordinates, indexed faces and tints.",
        "return {",
        "\tpalette = {",
    ]
    for r, g, b in PALETTE:
        lines.append(f"\t\tColor3.fromRGB({r}, {g}, {b}),")
    lines.extend(["\t},", "\tmeshes = {"])
    for name, p, tri, tint in meshes:
        packed = bytearray(struct.pack("<H", len(p)))
        packed.extend(np.rint(p * 10000).astype("<i2").tobytes())
        for (a, b, c), color in zip(tri, tint):
            packed.extend(struct.pack("<HHHB", a, b, c, color))
        lines.append(f'\t\t{name} = "{base64.b64encode(packed).decode()}",')
    lines.extend(["\t},", "\tshell = {"])
    # The fracture surface doubles as the low-memory silhouette.
    for name, p, tri in parts:
        if name not in ("Head", "Chest"):
            continue
        _, points, faces, colors = finish(name, p, tri, 24)
        lines.append(f"\t\t{name} = {{")
        lines.append("\t\t\tpoints = {")
        for x, y, z in points:
            lines.append(f"\t\t\t\tVector3.new({x}, {y}, {z}),")
        lines.extend(["\t\t\t},", "\t\t\tfaces = {"])
        for (a, b, c), color in zip(faces, colors):
            lines.append(f"\t\t\t\t{{ {a+1}, {b+1}, {c+1}, {min(color+1, 7)} }},")
        lines.extend(["\t\t\t},", "\t\t},"])
    lines.extend(["\t},", "}"])
    Path(output).write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(f)} source triangles -> {len(meshes)} sections, {sum(len(m[2]) for m in meshes)} triangles")


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    bake(args[0], args[1] if len(args) > 1 else "src/client/SentinelData.luau")
