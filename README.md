# TEI OpenShift

OpenShift-compatible Docker image for [Hugging Face Text Embeddings Inference (TEI)](https://github.com/huggingface/text-embeddings-inference).

## Problem

The official TEI image (`ghcr.io/huggingface/text-embeddings-inference:hopper-1.8.3`) fails on OpenShift because:

1. **`HOME=/root`** - Not writable by non-root users
2. **`/data` doesn't exist** - Required for `HUGGINGFACE_HUB_CACHE`
3. **No Triton cache directory** - Flash attention compiles kernels at runtime to `$HOME/.triton`

OpenShift runs containers with arbitrary UIDs (e.g., `1000620000`) and GID `0` (root group).

## Solution

This Dockerfile creates writable directories with proper group permissions:

| Directory | Purpose |
|-----------|---------|
| `/home/tei` | New HOME directory |
| `/home/tei/.triton` | Triton kernel cache (flash attention) |
| `/home/tei/.cache` | General cache |
| `/data` | HuggingFace model cache |

| Environment Variable | Value |
|---------------------|-------|
| `HOME` | `/home/tei` |
| `TRITON_CACHE_DIR` | `/home/tei/.triton` |
| `TRITON_HOME` | `/home/tei` |

## Build

```bash
docker build -t tei-openshift:hopper-1.8.3 .
```

## Test (simulate OpenShift)

```bash
docker run --rm -u 1000620000:0 --entrypoint /bin/bash tei-openshift:hopper-1.8.3 -c "
  echo 'HOME=' \$HOME
  touch \$HOME/test && rm \$HOME/test && echo 'HOME writable: YES'
  touch /home/tei/.triton/test && rm /home/tei/.triton/test && echo '.triton writable: YES'
  touch /data/test && rm /data/test && echo '/data writable: YES'
"
```

## Deploy on OpenShift

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: tei
spec:
  template:
    spec:
      containers:
      - name: tei
        image: your-registry/tei-openshift:hopper-1.8.3
        args:
          - --model-id
          - BAAI/bge-large-en-v1.5
        resources:
          limits:
            nvidia.com/gpu: 1
        volumeMounts:
          - name: model-cache
            mountPath: /data
      volumes:
        - name: model-cache
          persistentVolumeClaim:
            claimName: tei-models
```

## Compatibility

| Component | Version |
|-----------|---------|
| Base Image | `hopper-1.8.3` |
| CUDA | 12.2 |
| GPU | Hopper (H100, H200) |
| Driver | >= 470 (forward compatible with newer drivers) |

## License

Same as [text-embeddings-inference](https://github.com/huggingface/text-embeddings-inference).
