FROM alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e
ARG TARGETARCH
USER root
COPY apk-lock/ /locks/
RUN set -eux; case "$TARGETARCH" in amd64) arch=x86_64 ;; arm64) arch=aarch64 ;; *) exit 1 ;; esac; \
    mkdir /packages; cd /packages; \
    while read -r digest filename; do wget -q -O "$filename" "https://cdn.alpinelinux.org/v3.25/main/$arch/$filename"; done < "/locks/$TARGETARCH.sha256"; \
    sha256sum -c "/locks/$TARGETARCH.sha256"; apk add --no-network /packages/*.apk; \
    cd /; rm -rf /packages /locks; addgroup -g 1000 hhf; adduser -D -H -u 1000 -G hhf -s /sbin/nologin hhf; \
    mkdir -p /work /home/hhf; chown 1000:1000 /work /home/hhf; chmod 0755 /work /home/hhf
ENV HOME=/home/hhf
WORKDIR /work
USER 1000:1000
CMD ["gcc","--version"]
LABEL org.opencontainers.image.vendor="HHF Technology" org.opencontainers.image.title="HHF independent musl C and C++ build environment"
