#!/usr/bin/env python3
# Remove the cooperative-matrix shader-extension detection from ggml-vulkan's CMake.
# The fork's vendored ggml has an inconsistency: when glslc reports coopmat support the
# detection enables it in ggml-vulkan.cpp, but vulkan-shaders-gen doesn't emit the matching
# `*_cm1_*` / `*_cm2_*` shader data arrays -> "<name>_cm1_data was not declared" build error.
# Disabling the coopmat path makes the .cpp and the generated shaders consistent (it just
# falls back to non-coopmat matmul; minor perf hit, builds cleanly).
import re, sys
f = "/app/s2.cpp/ggml/src/ggml-vulkan/CMakeLists.txt"
s = open(f, encoding="utf-8").read()
# Disable ALL optional shader-feature detections — the fork's vendored ggml-vulkan.cpp
# references variant shaders (coopmat *_cm1_/*_cm2_, MMQ *_q8_1) that its bundled
# vulkan-shaders-gen doesn't actually emit. Turning every optional feature off makes the
# .cpp fall back to base shaders that DO exist, so it builds cleanly.
for ext in ("GL_KHR_cooperative_matrix", "GL_NV_cooperative_matrix2",
            "GL_EXT_integer_dot_product", "GL_EXT_bfloat16"):
    s2 = re.sub(r'[ \t]*test_shader_extension_support\(\s*"' + ext + r'".*?\)\s*\n',
                '', s, flags=re.S)
    print(("removed" if s2 != s else "NOT FOUND"), ext)
    s = s2
open(f, "w", encoding="utf-8").write(s)
