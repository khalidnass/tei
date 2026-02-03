FROM ghcr.io/huggingface/text-embeddings-inference:hopper-1.8.3

# Create writable home directory for non-root users
# OpenShift runs as arbitrary UID with GID 0, so we need group write permissions
RUN mkdir -p /home/tei && \
    # Copy all contents from /root to /home/tei (including hidden files)
    cp -a /root/. /home/tei/ 2>/dev/null || true && \
    # Create the HF cache directory (HUGGINGFACE_HUB_CACHE=/data)
    mkdir -p /data && \
    # Create Triton cache directory (used by flash attention kernels at runtime)
    mkdir -p /home/tei/.triton && \
    # Create torch/kernel cache directories
    mkdir -p /home/tei/.cache && \
    # Set ownership to root group and make group-writable
    chown -R 1001:0 /home/tei /data && \
    chmod -R g=u /home/tei /data && \
    # Ensure directories are accessible
    chmod 775 /home/tei /data /home/tei/.triton /home/tei/.cache

# Set environment for non-root operation
ENV HOME=/home/tei
# Set Triton cache to writable location (flash attention compiles kernels here)
ENV TRITON_CACHE_DIR=/home/tei/.triton
ENV TRITON_HOME=/home/tei

# Set working directory
WORKDIR /home/tei

# Keep original entrypoint and cmd from base image
# ENTRYPOINT ["text-embeddings-router"]
# CMD ["--json-output"]
