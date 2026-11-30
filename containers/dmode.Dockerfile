# syntax=docker/dockerfile:1
# DModE analysis container used by the DMODE process.
# Built from a local dmode checkout (the build context), so the pipeline uses exactly that version.
# Python packages are pinned in containers/dmode-requirements.txt (passed as the extra build
# context "pins"), so a rebuild does not silently change results through new package versions:
#   docker build -f containers/dmode.Dockerfile --build-context pins=containers \
#       -t jmiedema/dmode:0.6 /path/to/dmode
FROM python:3.12.16-slim

# procps provides `ps`, which Nextflow uses for task metrics
RUN apt-get update && apt-get install -y --no-install-recommends procps \
    && rm -rf /var/lib/apt/lists/*

COPY --from=pins dmode-requirements.txt /opt/dmode-requirements.txt
COPY . /opt/dmode

# pinned dependencies first (adjustText is imported by dmode but missing from its package
# dependencies and is part of the pins), then dmode itself without resolving dependencies;
# pip check fails the build if dmode needs a package or version that is not pinned
RUN pip install --no-cache-dir -r /opt/dmode-requirements.txt \
    && pip install --no-cache-dir --no-deps /opt/dmode \
    && pip check \
    && dmode --help > /dev/null

# matplotlib and numba (umap) need writable cache dirs when running as the host user
ENV MPLCONFIGDIR=/tmp/matplotlib \
    NUMBA_CACHE_DIR=/tmp/numba_cache

CMD ["bash"]
