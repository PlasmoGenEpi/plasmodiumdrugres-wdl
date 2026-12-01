# Thin helper images: the same Seqera Containers bases used by nf-core/plasmodiumdrugres
# modules, plus this repo's bin/ scripts at /opt/plasmodiumdrugres/bin.
#
# Build (linux/amd64 for Terra):
#   docker build --platform linux/amd64 \
#     --build-arg BASE_IMAGE=community.wave.seqera.io/library/r_tidyverse:7733a7ba430c76e1 \
#     -t plasmogenepi/plasmodiumdrugres-wdl:scripts-r .
#   docker build --platform linux/amd64 \
#     --build-arg BASE_IMAGE=community.wave.seqera.io/library/pmotools:49e8a88de6f47183 \
#     -t plasmogenepi/plasmodiumdrugres-wdl:scripts-pmo .
#
# Keep BASE_IMAGE digests in sync with conf/containers_docker_amd64.config in
# nf-core/plasmodiumdrugres, and refresh bin/ from that release before rebuilding.

ARG BASE_IMAGE=community.wave.seqera.io/library/r_tidyverse:7733a7ba430c76e1
FROM ${BASE_IMAGE}

COPY bin/ /opt/plasmodiumdrugres/bin/
RUN chmod +x /opt/plasmodiumdrugres/bin/*

ENV PATH="/opt/plasmodiumdrugres/bin:${PATH}"
