# Thin helper images: the same Seqera Containers bases used by nf-core/plasmodiumdrugres
# modules, plus this repo's bin/ scripts at /opt/plasmodiumdrugres/bin.
#
# Build (linux/amd64 for Terra):
#   docker build --platform linux/amd64 \
#     --build-arg BASE_IMAGE=community.wave.seqera.io/library/tidyverse_tables:c07d709009059eb9 \
#     -t plasmogenepi/plasmodiumdrugres-wdl:scripts-r .
#   docker build --platform linux/amd64 \
#     --build-arg BASE_IMAGE=community.wave.seqera.io/library/pmotools:b396e7b3d4cedca6 \
#     -t plasmogenepi/plasmodiumdrugres-wdl:scripts-pmo .
#
# Keep BASE_IMAGE digests in sync with conf/containers_docker_amd64.config in
# nf-core/plasmodiumdrugres, and refresh bin/ from that release before rebuilding.

ARG BASE_IMAGE=community.wave.seqera.io/library/tidyverse_tables:c07d709009059eb9
FROM ${BASE_IMAGE}

COPY bin/ /opt/plasmodiumdrugres/bin/
RUN chmod +x /opt/plasmodiumdrugres/bin/*

ENV PATH="/opt/plasmodiumdrugres/bin:${PATH}"
