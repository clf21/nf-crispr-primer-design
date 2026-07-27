ARG VERSION=1.0.0

## BUILD PHASE #########################################################
FROM alpine:3.23 AS build-base

# Install build dependencies
RUN apk --no-cache add \
      build-base \
      bzip2-dev \
      curl-dev \
      libtbb-dev \
      ncurses-dev \
      python3-dev \
      wget \
      xz-dev \
      zlib-dev

# Build primer design program in virtualenv
FROM build-base AS build-primer-design
ARG VERSION

COPY crispr-primer-design /build

RUN python3 -m venv /opt/primer-design \
 && source /opt/primer-design/bin/activate \
 && pip3 install --upgrade pip setuptools \
 && pip3 install /build \
 && [[ "$(CRISPR_primer_design --version)" == "${VERSION}" ]]

# Download and build Bowtie2 2.5.5
FROM build-base AS build-bowtie2

RUN cd /tmp && mkdir -p bowtie2 && cd /tmp/bowtie2 \
 && wget -O bowtie2.zip https://downloads.sourceforge.net/project/bowtie-bio/bowtie2/2.5.5/bowtie2-2.5.5-source.zip \
 && unzip bowtie2.zip \
 && cd bowtie2-2.5.5 \
 && make

# Download, build and install Samtools 1.24
FROM build-base AS build-samtools

RUN mkdir -p /tmp/samtools \
 && cd /tmp/samtools \
 && wget -O samtools.tar.gz https://github.com/samtools/samtools/releases/download/1.24/samtools-1.24.tar.bz2 \
 && tar -xf samtools.tar.gz \
 && cd samtools-1.24 \
 && ./configure --prefix=/opt/samtools \
 && make \
 && make install

# Download and install Bedtools 2.30.0
FROM build-base AS build-bedtools

RUN mkdir -p /opt/bedtools/bin \
 && cd /opt/bedtools/bin \
 && wget -O bedtools https://github.com/arq5x/bedtools2/releases/download/v2.31.1/bedtools.static.binary \
 && chmod 755 bedtools

## RUNTIME #############################################################

FROM alpine:3.23
ARG VERSION

# Install runtime dependencies
# Nextflow expects Bash and GNU coreutils to exist
RUN apk add --no-cache \
      bash \
      coreutils \
      libbz2 \
      libcurl \
      libtbb \
      ncurses-libs \
      perl \
      python3 \
      xz-libs \
      zlib

# Install primer design program
COPY --from=build-primer-design /opt/primer-design /opt/primer-design

# Install Bowtie2
COPY --from=build-bowtie2 \
  /tmp/bowtie2/bowtie2-2.5.5/bowtie2 \
  /tmp/bowtie2/bowtie2-2.5.5/bowtie2-align-s \
  /tmp/bowtie2/bowtie2-2.5.5/bowtie2-align-l \
  /tmp/bowtie2/bowtie2-2.5.5/bowtie2-build \
  /tmp/bowtie2/bowtie2-2.5.5/bowtie2-build-s \
  /tmp/bowtie2/bowtie2-2.5.5/bowtie2-build-l \
  /tmp/bowtie2/bowtie2-2.5.5/bowtie2-inspect \
  /tmp/bowtie2/bowtie2-2.5.5/bowtie2-inspect-s \
  /tmp/bowtie2/bowtie2-2.5.5/bowtie2-inspect-l \
  /opt/bowtie2/bin/

# Install Samtools
COPY --from=build-samtools /opt/samtools /opt/samtools

# Install Bedtools
COPY --from=build-bedtools /opt/bedtools /opt/bedtools

# Add binaries to PATH
ENV PATH $PATH:/opt/primer-design/bin:/opt/bowtie2/bin:/opt/samtools/bin:/opt/bedtools/bin

LABEL version="${VERSION}"
