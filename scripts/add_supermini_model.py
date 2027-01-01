"""Copies the board and puts a simplified ESP32-H2 SuperMini on U1, for images only.

Usage: add_supermini_model.py BOARD STACKED_BOARD MODULE_WRL
Dimensions in mm from the center of U1, x right, y towards the antenna, z = 0 on the board.
The heights match case/case.scad.
"""
import math
import sys

import pcbnew

SOCKET_H = 5
SPACER_H = 2.5
MODULE_PCB_T = 1
MODULE_Z = SOCKET_H + SPACER_H
MODULE_TOP = MODULE_Z + MODULE_PCB_T
PITCH = 2.54
PIN_X = 7.62
FITTED_PINS = [(-PIN_X, row) for row in (-4, -3, 4)] + [(PIN_X, row) for row in (-4, -3, -2, 1, 2, 3, 4)]

BLACK = (0.06, 0.06, 0.07)
PLASTIC = (0.13, 0.13, 0.14)
GOLD = (0.85, 0.68, 0.25)
WHITE = (0.9, 0.9, 0.88)
METAL = (0.75, 0.75, 0.77)

LIBRARY_PARTS = [  # KiCad model, x, y, rotation about z
    ("Connector_USB.3dshapes/USB_C_Receptacle_GCT_USB4105-xx-A_16P_TopMnt_Horizontal.step", 0, -9.3, 0),
    ("Package_DFN_QFN.3dshapes/QFN-32-1EP_4x4mm_P0.4mm_EP2.65x2.65mm.step", 0, 1, 45),
    ("Crystal.3dshapes/Crystal_SMD_3225-4Pin_3.2x2.5mm.step", -3.8, 4.4, 90),
    ("LED_SMD.3dshapes/LED_0603_1608Metric.step", 4.4, -3.2, 90),
]


def prism(outline, z0, z1, color):
    n = len(outline)
    points = [(x, y, z) for z in (z0, z1) for x, y in outline]
    faces = [list(range(n))[::-1], list(range(n, 2 * n))]
    faces += [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
    # KiCad reads VRML in units of 0.1 inch
    coords = ", ".join(" ".join(f"{v / 2.54:.5f}" for v in p) for p in points)
    index = ", ".join(", ".join(map(str, face)) + ", -1" for face in faces)
    rgb = " ".join(map(str, color))
    return (
        f"Shape {{ appearance Appearance {{ material Material {{ diffuseColor {rgb} "
        "specularColor 0.1 0.1 0.1 shininess 0.2 } } geometry IndexedFaceSet { "
        f"coord Coordinate {{ point [ {coords} ] }} coordIndex [ {index} ] }} }}\n"
    )


def box(x, y, width, depth, z0, z1, color):
    w, d = width / 2, depth / 2
    return prism([(x - w, y - d), (x + w, y - d), (x + w, y + d), (x - w, y + d)], z0, z1, color)


def disc(x, y, diameter, z0, z1, color):
    angles = [math.tau * i / 24 for i in range(24)]
    return prism([(x + diameter / 2 * math.cos(a), y + diameter / 2 * math.sin(a)) for a in angles], z0, z1, color)


def module_vrml():
    shapes = [box(0, 0, 18.4, 24, MODULE_Z, MODULE_TOP, BLACK)]
    for x in (-PIN_X, PIN_X):
        for row in range(-4, 5):
            y = row * PITCH
            shapes.append(disc(x, y, 1.6, MODULE_TOP, MODULE_TOP + 0.03, GOLD))
            if (x, row) in FITTED_PINS:
                shapes.append(box(x, y, 2.5, 2.52, 0.05, SOCKET_H - 0.05, PLASTIC))
                shapes.append(box(x, y, 2.3, 2.3, SOCKET_H + 0.05, MODULE_Z, PLASTIC))
                shapes.append(box(x, y, 0.64, 0.64, -3, MODULE_TOP + 1, GOLD))
            else:
                shapes.append(disc(x, y, 1, MODULE_TOP + 0.03, MODULE_TOP + 0.05, BLACK))
    shapes.append(box(0, 10.6, 5.2, 1.6, MODULE_TOP, MODULE_TOP + 0.9, WHITE))
    for x in (-3.4, 3.4):
        shapes.append(box(x, -3.9 if x < 0 else 6.6, 2.6, 1.8, MODULE_TOP, MODULE_TOP + 0.6, METAL))
        shapes.append(disc(x, -3.9 if x < 0 else 6.6, 1.1, MODULE_TOP + 0.6, MODULE_TOP + 0.9, WHITE))
    return "#VRML V2.0 utf8\n" + "".join(shapes)


def model(path, x=0, y=0, z=0, rotation=0):
    m = pcbnew.FP_3DMODEL()
    m.m_Filename = path
    m.m_Offset = pcbnew.VECTOR3D(x, y, z)
    m.m_Rotation = pcbnew.VECTOR3D(0, 0, rotation)
    return m


def main():
    board_path, stacked_path, wrl_path = sys.argv[1:]
    with open(wrl_path, "w") as f:
        f.write(module_vrml())
    board = pcbnew.LoadBoard(board_path)
    models = board.FindFootprintByReference("U1").Models()
    models.push_back(model(wrl_path))
    for name, x, y, rotation in LIBRARY_PARTS:
        models.push_back(model("${KICAD10_3DMODEL_DIR}/" + name, x, y, MODULE_TOP, rotation))
    pcbnew.SaveBoard(stacked_path, board)


main()
