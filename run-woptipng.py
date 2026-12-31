#!/usr/bin/env python3

import os
import runpy
import sys


# Keep concurrent worker diagnostics separate from the parent's result summary.
os.register_at_fork(after_in_child=lambda: os.dup2(2, 1))
sys.argv = sys.argv[1:]
runpy.run_path(sys.argv[0], run_name="__main__")
