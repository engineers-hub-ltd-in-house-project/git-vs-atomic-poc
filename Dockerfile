FROM ubuntu:24.04
ARG ATOMIC_VERSION=v0.24.0
RUN apt-get update -qq && apt-get install -y -qq git python3 ca-certificates curl >/dev/null
RUN mkdir /opt/atomic && cd /opt/atomic \
 && B=https://github.com/atomicdotdev/atomic/releases/download/$ATOMIC_VERSION F=atomic-x86_64-unknown-linux-gnu.tar.gz \
 && curl -fsSLO $B/$F && curl -fsSL $B/checksums-sha256.txt | grep "$F" | sha256sum -c - \
 && tar xzf $F && rm $F && ln -s /opt/atomic/atomic /usr/local/bin/atomic
COPY scripts /s
RUN useradd -m poc
USER poc
WORKDIR /home/poc
