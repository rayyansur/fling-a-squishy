"""Pet egg piece egg_pedestal (art/models/_eggs.py)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _eggs as _m  # noqa: E402

ROBLOX_MATERIALS = _m.ROBLOX_MATERIALS


def build(bpy, kit):
    _m.build(bpy, kit, "egg_pedestal")
