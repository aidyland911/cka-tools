# cka-tools: one Dockerfile, two matching images.
#
#   docker build --target alpine -t cka-tools:v8-alpine .
#   docker build --target debian -t cka-tools:v8-debian .
#
# Both get the same tool binaries and dotfiles from the shared "rootfs" stage.
# Only the OS packages, tmux and the Python tools are built per distribution.
# amd64 only.

# ============ Versions: the only place to change them ============
# When you bump a version, update its SHA256 too, or the build fails.
ARG ALPINE_IMAGE=alpine:3.25.1@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e
ARG DEBIAN_IMAGE=debian:trixie-20261218-slim@sha256:00c35bfc1a290d7051b4578277483e0d386a7e89d18490173875d510fb2688cb

ARG KUBECTL_VERSION=1.38.0
ARG KUBECTL_SHA256=1926169e7cc6b4db41157ea544fb523ef2bf610602d2685839e5628fea9c6cdd
ARG KUBECTX_VERSION=0.11.0
ARG KUBECTX_SHA256=08e031c54fbffb3f100e904e4eae94bba2730fedf4869921fda79e4d7a8f5d4c
ARG KUBENS_SHA256=326c021c7b35468ed9a187b361198d0f22ae32828139c65eb6670c0d8301cc09
ARG HELM_VERSION=4.3.3
ARG HELM_SHA256=6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656
ARG KUSTOMIZE_VERSION=5.8.3
ARG KUSTOMIZE_SHA256=cb9e31198d3f63b44848bd0afc4c8efc56e6cfef9c93a4a39a211940e6decd61
ARG YQ_VERSION=4.55.1
ARG YQ_SHA256=6e92be74575f4a03255b0aff9f7fcba37071a26c955387d4f62ca21ed4e190e9
ARG STERN_VERSION=1.35.0
ARG STERN_SHA256=03729b01a8fcfab25f6ea53389bd38bc37400ff86d90cd2dcda541f248cf843e
ARG K9S_VERSION=0.60.0
ARG K9S_SHA256=5a85507b091a02d5891c90c2265d94f3ceb87b37bd9104f463fb919e7d71c53d
ARG STARSHIP_VERSION=1.28.0
ARG STARSHIP_SHA256=fbb1a6b10f148b0cc7a174601430d0f29b80df2a115f2ab2cfc3b1c744df0e04
ARG FIGURINE_VERSION=1.3.0
ARG FIGURINE_SHA256=e72430de0ca4b4b4548495d803856f5fec223f43c59a97a0bfcc714710d5032a
ARG OMP_VERSION=31.7.0
ARG OMP_SHA256=bcc5daab2b979254e83c0dcd2d8b72580f07ced682eafb4c6cd68229c9686664
ARG LNAV_VERSION=0.14.1
ARG LNAV_SHA256=ec1750f0a6962eed6bb85ad4249457894f190e961277c56d69c47eecce9e705e
ARG NEAT_VERSION=2.0.4
ARG NEAT_SHA256=2a4e0ce4988554e39e66135f3e6894434e7c8629fb173f40bc4e160dbc7f3f25
ARG JLESS_VERSION=0.9.0
ARG JLESS_COMMIT=21dd6100edb47145bb9570931bec29697bcd0d9b
ARG TMUX_VERSION=3.8a
ARG TMUX_SHA256=fabf29af2d69e2760f3d07aed912f281907290a25ec4459e31e4b8cff154d0c9
ARG TMUX_LOGGING_COMMIT=b5c5f7b9bc679ca161a442e932d6186da8d3538f

# ============ Pinned base images ============
FROM ${ALPINE_IMAGE} AS alpine-base
FROM ${DEBIAN_IMAGE} AS debian-base

# ============ Shared: download and verify static binaries ============
FROM alpine-base AS tools
ARG KUBECTL_VERSION KUBECTL_SHA256 KUBECTX_VERSION KUBECTX_SHA256 KUBENS_SHA256
ARG HELM_VERSION HELM_SHA256 KUSTOMIZE_VERSION KUSTOMIZE_SHA256
ARG YQ_VERSION YQ_SHA256 STERN_VERSION STERN_SHA256 K9S_VERSION K9S_SHA256
ARG STARSHIP_VERSION STARSHIP_SHA256 FIGURINE_VERSION FIGURINE_SHA256
ARG OMP_VERSION OMP_SHA256 LNAV_VERSION LNAV_SHA256 NEAT_VERSION NEAT_SHA256 JLESS_VERSION
ARG TMUX_VERSION TMUX_SHA256 TMUX_LOGGING_COMMIT
RUN apk add --no-cache curl git
WORKDIR /dl
COPY --chmod=0755 <<'EOF' /usr/local/bin/fetch
#!/bin/sh
# fetch URL SHA256 FILE
set -eu
curl -fsSL --retry 3 -o "$3" "$1"
echo "$2  $3" | sha256sum -c -
EOF
RUN set -eux; \
    gh=https://github.com; out=/out; mkdir -p "$out"; \
    fetch "https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/amd64/kubectl" "$KUBECTL_SHA256" "$out/kubectl"; \
    fetch "$gh/mikefarah/yq/releases/download/v${YQ_VERSION}/yq_linux_amd64" "$YQ_SHA256" "$out/yq"; \
    fetch "$gh/ahmetb/kubectx/releases/download/v${KUBECTX_VERSION}/kubectx_v${KUBECTX_VERSION}_linux_x86_64.tar.gz" "$KUBECTX_SHA256" kubectx.tgz; \
    fetch "$gh/ahmetb/kubectx/releases/download/v${KUBECTX_VERSION}/kubens_v${KUBECTX_VERSION}_linux_x86_64.tar.gz" "$KUBENS_SHA256" kubens.tgz; \
    fetch "https://get.helm.sh/helm-v${HELM_VERSION}-linux-amd64.tar.gz" "$HELM_SHA256" helm.tgz; \
    fetch "$gh/kubernetes-sigs/kustomize/releases/download/kustomize%2Fv${KUSTOMIZE_VERSION}/kustomize_v${KUSTOMIZE_VERSION}_linux_amd64.tar.gz" "$KUSTOMIZE_SHA256" kustomize.tgz; \
    fetch "$gh/stern/stern/releases/download/v${STERN_VERSION}/stern_${STERN_VERSION}_linux_amd64.tar.gz" "$STERN_SHA256" stern.tgz; \
    fetch "$gh/derailed/k9s/releases/download/v${K9S_VERSION}/k9s_Linux_amd64.tar.gz" "$K9S_SHA256" k9s.tgz; \
    fetch "$gh/starship/starship/releases/download/v${STARSHIP_VERSION}/starship-x86_64-unknown-linux-musl.tar.gz" "$STARSHIP_SHA256" starship.tgz; \
    fetch "$gh/arsham/figurine/releases/download/v${FIGURINE_VERSION}/figurine_linux_amd64_v${FIGURINE_VERSION}.tar.gz" "$FIGURINE_SHA256" figurine.tgz; \
    for t in kubectx kubens kustomize stern k9s starship; do tar -xzf "$t.tgz" -C "$out" "$t"; done; \
    tar -xzf helm.tgz -C "$out" --strip-components=1 linux-amd64/helm; \
    tar -xzf figurine.tgz -C "$out" --strip-components=1 deploy/figurine; \
    chown 0:0 "$out"/*; chmod 0755 "$out"/*
RUN set -eux; \
    gh=https://github.com; \
    fetch "$gh/JanDeDobbeleer/oh-my-posh/releases/download/v${OMP_VERSION}/posh-linux-amd64" "$OMP_SHA256" /out/oh-my-posh; \
    fetch "$gh/tstack/lnav/releases/download/v${LNAV_VERSION}/lnav-${LNAV_VERSION}-linux-musl-x86_64.zip" "$LNAV_SHA256" lnav.zip; \
    fetch "$gh/itaysk/kubectl-neat/releases/download/v${NEAT_VERSION}/kubectl-neat_linux_amd64.tar.gz" "$NEAT_SHA256" neat.tgz; \
    unzip -p lnav.zip "lnav-${LNAV_VERSION}/lnav" > /out/lnav; \
    tar -xzf neat.tgz -C /out kubectl-neat; \
    chown 0:0 /out/kubectl-neat; chmod 0755 /out/oh-my-posh /out/lnav /out/kubectl-neat
# tmux source, compiled once per distribution below
RUN fetch "https://github.com/tmux/tmux/releases/download/${TMUX_VERSION}/tmux-${TMUX_VERSION}.tar.gz" "$TMUX_SHA256" /tmux.tgz
# a commit hash already verifies its own contents
RUN git clone -q https://github.com/tmux-plugins/tmux-logging /tmux-logging \
    && git -C /tmux-logging checkout -q "$TMUX_LOGGING_COMMIT" \
    && rm -rf /tmux-logging/.git
# verify-cka-tools compares the installed tools with this list
RUN printf '%s %s\n' \
      kubectl "$KUBECTL_VERSION" kubectx "$KUBECTX_VERSION" kubens "$KUBECTX_VERSION" \
      helm "$HELM_VERSION" kustomize "$KUSTOMIZE_VERSION" yq "$YQ_VERSION" \
      stern "$STERN_VERSION" k9s "$K9S_VERSION" starship "$STARSHIP_VERSION" \
      oh-my-posh "$OMP_VERSION" lnav "$LNAV_VERSION" kubectl-neat "$NEAT_VERSION" jless "$JLESS_VERSION" \
      tmux "$TMUX_VERSION" > /versions

# ============ Shared: jless, built so that copying works without a desktop ============
# Static, so the same binary runs on Alpine and Debian.
FROM alpine-base AS jless
ARG JLESS_VERSION JLESS_COMMIT
RUN apk add --no-cache cargo git
RUN git clone -q --depth 1 --branch "v${JLESS_VERSION}" https://github.com/PaulJuliusMartinez/jless /src \
    && test "$(git -C /src rev-parse HEAD)" = "$JLESS_COMMIT"
COPY jless-clipboard/ /jless-clipboard/
WORKDIR /src
# --target keeps the static flags away from build-time helpers
RUN printf '\n[patch.crates-io]\nclipboard = { path = "/jless-clipboard" }\n' >> Cargo.toml \
    && cargo update -p clipboard \
    && target="$(rustc -vV | sed -n 's/^host: //p')" \
    && RUSTFLAGS="-C target-feature=+crt-static -C strip=symbols" cargo build --release --target "$target" \
    && install -D "target/$target/release/jless" /out/jless

# ============ Shared: every file that is identical in both images ============
FROM scratch AS rootfs
COPY --from=tools /out/ /usr/local/bin/
COPY --from=jless /out/ /usr/local/bin/
COPY --from=tools /versions /usr/local/share/cka-tools/versions
COPY --chmod=0755 bin/ /usr/local/bin/
COPY --chmod=0755 pomo/pomo /usr/local/bin/pomo
COPY --chmod=0755 entrypoint.sh /entrypoint.sh
COPY bashrc.d/ /etc/bashrc.d/
COPY --chown=1000:1000 home/student/ /home/student/
COPY --chown=1000:1000 pomo/vars /home/student/.cache/pomo/vars
COPY --from=tools --chown=1000:1000 /tmux-logging/ /home/student/tmux-logging/

# ============ Alpine: builders ============
FROM alpine-base AS alpine-tmux
RUN apk add --no-cache build-base bison libevent-dev ncurses-dev pkgconf
COPY --from=tools /tmux.tgz /tmp/
WORKDIR /src
RUN tar -xzf /tmp/tmux.tgz --strip-components=1 \
    && ./configure && make -j"$(nproc)" && make install DESTDIR=/out && strip /out/usr/local/bin/tmux

# thefuck needs pkg_resources, which newer setuptools removed. Installing the
# pinned setuptools first and turning off build isolation makes pip use it.
FROM alpine-base AS alpine-python
RUN apk add --no-cache build-base git linux-headers python3-dev
COPY requirements.txt /tmp/
RUN python3 -m venv /opt/pytools \
    && /opt/pytools/bin/pip install --no-cache-dir "$(grep ^setuptools== /tmp/requirements.txt)" \
    && /opt/pytools/bin/pip install --no-cache-dir --no-build-isolation -r /tmp/requirements.txt

# ============ Debian: builders ============
FROM debian-base AS debian-tmux
RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential bison libevent-dev libncurses-dev pkg-config \
    && rm -rf /var/lib/apt/lists/*
COPY --from=tools /tmux.tgz /tmp/
WORKDIR /src
RUN tar -xzf /tmp/tmux.tgz --strip-components=1 \
    && ./configure && make -j"$(nproc)" && make install DESTDIR=/out && strip /out/usr/local/bin/tmux

FROM debian-base AS debian-python
RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential ca-certificates git python3-dev python3-venv \
    && rm -rf /var/lib/apt/lists/*
COPY requirements.txt /tmp/
RUN python3 -m venv /opt/pytools \
    && /opt/pytools/bin/pip install --no-cache-dir "$(grep ^setuptools== /tmp/requirements.txt)" \
    && /opt/pytools/bin/pip install --no-cache-dir --no-build-isolation -r /tmp/requirements.txt

# ============ Final image: Debian ============
FROM debian-base AS debian
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bash-completion bind9-dnsutils ca-certificates curl figlet file fzf git gnupg \
        iproute2 iputils-ping jq less libevent-core-2.1-7t64 libtinfo6 \
        mtr-tiny ncdu net-tools \
        openssh-client openssl procps python3 sudo traceroute tree unzip vim wget \
    && rm -rf /var/lib/apt/lists/* \
    && useradd -m -u 1000 -s /bin/bash student \
    && echo 'student ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/90-student \
    && chmod 0440 /etc/sudoers.d/90-student
COPY --from=debian-tmux /out/usr/local/bin/tmux /usr/local/bin/tmux
COPY --from=debian-python /opt/pytools /opt/pytools
COPY --from=rootfs / /
RUN ln -s /opt/pytools/bin/thefuck /opt/pytools/bin/tldr /opt/pytools/bin/lolcat /usr/local/bin/ \
    && install -d -o student -g student /home/student/.kube /home/student/.cache /home/student/.config /work \
    && install -d -o student -g student -m 0700 /home/student/.cache/pomo

ENV TZ=Etc/UTC LANG=C.UTF-8 SHELL=/bin/bash USER=student \
    STARSHIP_CONFIG=/home/student/.config/starship.toml \
    KUBECONFIG=/home/student/.kube/config
USER student
WORKDIR /home/student
ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash", "-l"]
ARG IMAGE_VERSION=dev
ARG IMAGE_REVISION=unknown
LABEL org.opencontainers.image.title="cka-tools" \
      org.opencontainers.image.description="CKA prep toolbox on Debian" \
      org.opencontainers.image.source="https://github.com/aidyland911/cka-tools" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${IMAGE_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}"

# ============ Final image: Alpine (default) ============
FROM alpine-base AS alpine
RUN apk add --no-cache \
        bash bash-completion bind-tools ca-certificates coreutils curl figlet file fzf git gnupg \
        iproute2 iputils jq less libevent mtr ncdu ncurses-libs ncurses-terminfo-base net-tools \
        openssh-client openssl procps-ng python3 sudo tar traceroute tree unzip vim wget \
    && adduser -D -u 1000 -s /bin/bash student \
    && echo 'student ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/90-student \
    && chmod 0440 /etc/sudoers.d/90-student
COPY --from=alpine-tmux /out/usr/local/bin/tmux /usr/local/bin/tmux
COPY --from=alpine-python /opt/pytools /opt/pytools
COPY --from=rootfs / /
RUN ln -s /opt/pytools/bin/thefuck /opt/pytools/bin/tldr /opt/pytools/bin/lolcat /usr/local/bin/ \
    && install -d -o student -g student /home/student/.kube /home/student/.cache /home/student/.config /work \
    && install -d -o student -g student -m 0700 /home/student/.cache/pomo

ENV TZ=Etc/UTC LANG=C.UTF-8 SHELL=/bin/bash USER=student \
    STARSHIP_CONFIG=/home/student/.config/starship.toml \
    KUBECONFIG=/home/student/.kube/config
USER student
WORKDIR /home/student
ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash", "-l"]
ARG IMAGE_VERSION=dev
ARG IMAGE_REVISION=unknown
LABEL org.opencontainers.image.title="cka-tools" \
      org.opencontainers.image.description="CKA prep toolbox on Alpine" \
      org.opencontainers.image.source="https://github.com/aidyland911/cka-tools" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${IMAGE_VERSION}" \
      org.opencontainers.image.revision="${IMAGE_REVISION}"
