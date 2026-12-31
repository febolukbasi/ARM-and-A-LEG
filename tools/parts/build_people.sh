#!/bin/bash
# Builds people from the settings in heads.py and bodies.py into assets/bodies and assets/heads.
# Usage: tools/parts/build_people.sh WORK_DIR outfits NAME...     or     ... WORK_DIR heads NAME...
# Setup once: python3 -m venv VENV && VENV/bin/pip install bpy fast_simplification trimesh scipy scikit-image pillow numpy
#             then PYTHON=VENV/bin/python tools/parts/build_people.sh ...
cd "$(dirname "$0")/../.."; W=$1; WHAT=$2; shift 2; PY=${PYTHON:-python3}; mkdir -p "$W/body" "$W/light" "$W/hsrc" "$W/rig"
if [ "$WHAT" = outfits ]; then
  N=""; for w in "$@"; do for p in torso pelvis arm_upper arm_lower hand leg_upper leg_lower foot; do N="$N ${w}_$p"; done; done
  $PY tools/parts/build_parts.py "$W/body" $N 2>&1 | grep -A9 FAILED
  export THREADS=1 OMP_NUM_THREADS=1; k=0
  for w in "$@"; do
    ( $PY tools/parts/lighten.py "$W/light" 2000 512 "$W"/body/${w}_{pelvis,arm_upper,arm_lower,leg_upper,leg_lower,foot}/*.glb
      $PY tools/parts/lighten.py "$W/light" 2400 512 "$W"/body/${w}_hand/*.glb
      $PY tools/parts/lighten.py "$W/light" 4500 1024 "$W"/body/${w}_torso/*.glb ) 2>&1 | grep "^LIGHT" &
    k=$((k+1)); [ $((k%4)) = 0 ] && wait
  done; wait; for w in "$@"; do cp "$W"/light/${w}_*.glb assets/bodies/; done
else
  N=""; for w in "$@"; do N="$N head_$w"; done
  $PY tools/parts/build_parts.py "$W/body" $N 2>&1 | grep -A9 FAILED
  export THREADS=1 OMP_NUM_THREADS=1; k=0
  for w in "$@"; do cp "$W/body/head_$w/head_$w.glb" "$W/hsrc/"
    $PY tools/parts/rig_head.py "$W/rig" "$W/hsrc" $w 2>&1 | grep -A12 "^RIG" & k=$((k+1)); [ $((k%4)) = 0 ] && wait
  done; wait; for w in "$@"; do cp "$W/rig/head_$w.glb" assets/heads/; done
fi
