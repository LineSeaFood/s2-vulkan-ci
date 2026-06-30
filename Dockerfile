# syntax=docker/dockerfile:1
# Build the mach92432/s2.cpp Vulkan fork into a runnable image (in CI, on stable hardware).
# Vulkan engine: faster than the CUDA q8 build, supports split q4 models, fast cloning.
# Model is NOT baked — mount the split GGUFs at /models.

############################ build stage ############################
FROM ubuntu:22.04 AS build
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        cmake build-essential git ca-certificates wget gnupg python3 \
        libvulkan-dev vulkan-tools libasio-dev \
    && rm -rf /var/lib/apt/lists/*

# glslc (not in Ubuntu apt) via the LunarG Vulkan SDK repo
RUN wget -qO /etc/apt/trusted.gpg.d/lunarg.asc https://packages.lunarg.com/lunarg-signing-key-pub.asc \
 && wget -qO /etc/apt/sources.list.d/lunarg-vulkan-jammy.list https://packages.lunarg.com/vulkan/lunarg-vulkan-jammy.list \
 && apt-get update && apt-get install -y --no-install-recommends vulkan-sdk \
 && rm -rf /var/lib/apt/lists/*

# Crow (HTTP server framework the fork uses)
RUN git clone --depth 1 https://github.com/CrowCpp/Crow.git /opt/crow \
 && cmake -S /opt/crow -B /opt/crow/build -DCROW_BUILD_EXAMPLES=OFF -DCROW_BUILD_TESTS=OFF \
 && cmake --install /opt/crow/build

# the fork + coopmat workaround
RUN git clone --depth 1 https://github.com/mach92432/s2.cpp.git /app/s2.cpp
COPY patch_coopmat.py /tmp/patch_coopmat.py
RUN python3 /tmp/patch_coopmat.py

RUN cmake -S /app/s2.cpp -B /app/s2.cpp/build -DCMAKE_BUILD_TYPE=Release -DS2_VULKAN=ON \
 && cmake --build /app/s2.cpp/build --parallel "$(nproc)"

############################ runtime stage ############################
FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        libvulkan1 libgomp1 ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY --from=build /app/s2.cpp/build/s2 /usr/local/bin/s2
COPY --from=build /app/s2.cpp/build/ /tmp/buildout/
RUN find /tmp/buildout -name 'libggml*.so*' -exec cp {} /usr/local/lib/ \; \
 && rm -rf /tmp/buildout && ldconfig
COPY --from=build /app/s2.cpp/tokenizer.json /app/tokenizer.json
WORKDIR /app

# NVIDIA Vulkan ICD is injected by the nvidia container runtime when these are set
ENV NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=all \
    MODEL=/models/s2-pro-q4_k_m-transformer-only.gguf \
    CODEC=/models/s2-pro-q4_k_m-codec-only.gguf \
    PORT=8081
EXPOSE 8081
CMD ["sh","-c","s2 -v 0 --codec-vulkan 0 --model ${MODEL} --model-codec ${CODEC} --port ${PORT}"]
