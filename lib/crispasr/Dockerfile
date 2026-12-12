ARG UBUNTU_IMAGE
FROM ${UBUNTU_IMAGE}
ARG CRISPASR_COMMIT
ARG BACKEND=vulkan
RUN apt-get update && apt-get install -y --no-install-recommends build-essential cmake git ca-certificates \
      libvulkan-dev glslc spirv-headers mesa-vulkan-drivers \
 && rm -rf /var/lib/apt/lists/*
RUN git clone https://github.com/CrispStrobe/CrispASR /src && cd /src && git checkout "$CRISPASR_COMMIT" \
 && git submodule update --init --recursive --depth 1
WORKDIR /src
RUN case "$BACKEND" in vulkan) f=-DGGML_VULKAN=ON ;; rocm) f=-DGGML_HIP=ON ;; cuda) f=-DGGML_CUDA=ON ;; *) f= ;; esac \
 && cmake -B build -DCMAKE_BUILD_TYPE=Release -DCRISPASR_BUILD_TESTS=OFF $f \
 && cmake --build build --target crispasr-cli -j"$(nproc)"
ENV HOME=/tmp
USER 65534:65534
ENTRYPOINT ["/src/build/bin/crispasr"]
