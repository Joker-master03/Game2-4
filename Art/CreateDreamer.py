"""Compatibility entry point; the editable Blender source lives in BlenderSource."""
import os
import runpy

project_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
source_script = os.path.join(project_dir, "BlenderSource", "CreateDreamer.py")
runpy.run_path(source_script, run_name="__main__")
