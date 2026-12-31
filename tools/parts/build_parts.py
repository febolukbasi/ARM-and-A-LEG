"""Builds body parts in parallel. Usage: python build_parts.py OUT_DIR [name ...]"""
import contextlib
import io
import os
import sys
import time
import traceback
from multiprocessing import Pool
os.environ.setdefault("OMP_NUM_THREADS", "1")


def catalogue():
    from organs import ORGANS
    from limbs import LIMBS
    from heads import HEADS
    from bodies import BODIES
    from variants import TABLE
    from vehicles import VEHICLES
    from animals import ANIMALS
    return {**ORGANS, **LIMBS, **HEADS, **TABLE, **BODIES, **VEHICLES, **ANIMALS}


def one(job):
    name, out = job
    from severed_leg import export
    t = time.time()
    try:
        layers = catalogue()[name][0]()
        os.makedirs(f"{out}/{name}", exist_ok=True)
        with contextlib.redirect_stdout(io.StringIO()):
            export(layers, f"{out}/{name}/{name}.glb")
        return f"{name:12} {sum(len(m.faces) for m, _, _ in layers.values()):7} tris {time.time() - t:5.1f}s"
    except Exception:
        return f"{name} FAILED\n{traceback.format_exc()[-700:]}"


if __name__ == "__main__":
    names = sys.argv[2:] or list(catalogue())
    with Pool(4, maxtasksperchild=1) as pool:
        for r in pool.imap_unordered(one, [(n, sys.argv[1]) for n in names], chunksize=1):
            print(r, flush=True)
