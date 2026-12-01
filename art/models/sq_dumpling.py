"""Squishy: dumpling (v2). Body and Accent are recoloured per subtype in game (Config/Squishies)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _sq2 import ROBLOX_MATERIALS, build_type  # noqa: E402,F401


def build(bpy, kit):
    build_type(bpy, kit, "dumpling")
