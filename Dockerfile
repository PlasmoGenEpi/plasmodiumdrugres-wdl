FROM mambaorg/micromamba:2.3.3

LABEL org.opencontainers.image.title="plasmogenepi/plasmodiumdrugres"
LABEL org.opencontainers.image.description="WDL/Terra runtime for plasmodiumdrugres pipeline"

# Helper scripts (bin/) are taken from the nf-core pipeline at this commit so the WDL
# runs exactly the same code. Update together with environment.yml.
ARG PLASMODIUMDRUGRES_REPO="nf-core/plasmodiumdrugres"
ARG PLASMODIUMDRUGRES_REF="a333327a245ccb3c0f1a37167a7afe670c35894e"

USER root

RUN apt-get update && \
    apt-get install -yq --no-install-recommends ca-certificates curl gawk procps && \
    rm -rf /var/lib/apt/lists/*

COPY --chown=$MAMBA_USER:$MAMBA_USER environment.yml /tmp/environment.yml
RUN micromamba install -y -n base -f /tmp/environment.yml && \
    micromamba clean --all --yes

RUN mkdir -p /opt/plasmodiumdrugres && \
    curl -fsSL "https://github.com/${PLASMODIUMDRUGRES_REPO}/archive/${PLASMODIUMDRUGRES_REF}.tar.gz" \
      | tar -xz -C /opt/plasmodiumdrugres --strip-components=1 --wildcards '*/bin/*' && \
    chmod +x /opt/plasmodiumdrugres/bin/*

# Cromwell does not run the micromamba entrypoint, so expose the environment directly.
ENV PATH="/opt/conda/lib/R/library/PGEcore/exec:/opt/plasmodiumdrugres/bin:/opt/conda/bin:${PATH}" \
    PYTHONNOUSERSITE=1 \
    R_PROFILE_USER="/.Rprofile" \
    R_ENVIRON_USER="/.Renviron"

RUN test -x /opt/conda/lib/R/library/PGEcore/exec/translate_loci_of_interest && \
    test -f /opt/plasmodiumdrugres/bin/concat_tables.R && \
    pmotools-python --version
