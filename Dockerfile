FROM alpine:3.25.1

ARG ISTIO_VERSION=1.28.1
ARG SMCTL_VERSION=v1.12.3
ARG KREW_VERSION=v0.5.0
ARG KYMA_VERSION=3.5.0
ARG MODULECTL_VERSION=3.5.0
ARG TARGETOS
ARG TARGETARCH

COPY ./scripts/* /usr/bin/

RUN apk update

RUN apk add --no-cache \
    gcompat \
    ca-certificates \
    curl \
    wget \
    git \
    sudo \
    jq \
    yq \
    gnupg \
    lsb-release-minimal  \
    inetutils-telnet \
    tcpdump \
    openssl \
    openssh-client-default \
    unzip \
    procps \
    libxext-dev \
    libxrender-dev \
    libxtst-dev \
    libxi-dev \
    freetype-dev \
    make \
    cmake \
    opentofu \
    kubectl \
    helm

# Install krew
# https://krew.sigs.k8s.io/docs/user-guide/setup/install/
RUN set -x; TMPDIR="$(mktemp -d)"; cd ${TMPDIR} && \
    KREW="krew-${TARGETOS}_${TARGETARCH}" && \
    curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/download/${KREW_VERSION}/${KREW}.tar.gz" && \
    curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/download/${KREW_VERSION}/${KREW}.tar.gz.sha256" && \
    echo "$(cat "${KREW}.tar.gz.sha256")  ${KREW}.tar.gz" | sha256sum -c - && \
    tar zxvf "${KREW}.tar.gz" && \
    ./"${KREW}" install krew && \
    rm -r ${TMPDIR}

ENV PATH="$PATH:/root/.krew/bin"

RUN kubectl krew install ctx
RUN kubectl krew install ns
RUN kubectl krew install oidc-login

# Install istioctl
# https://istio.io/latest/docs/setup/getting-started/#download
RUN ISTIO_ARCH="$(uname -m | sed 's/x86_64/amd64/;s/aarch64/arm64/')" && \
    ISTIO_TMPDIR="$(mktemp -d)" && \
    curl -fsSL "https://github.com/istio/istio/releases/download/${ISTIO_VERSION}/istioctl-${ISTIO_VERSION}-linux-${ISTIO_ARCH}.tar.gz" -o "${ISTIO_TMPDIR}/istioctl.tar.gz" && \
    curl -fsSL "https://github.com/istio/istio/releases/download/${ISTIO_VERSION}/istioctl-${ISTIO_VERSION}-linux-${ISTIO_ARCH}.tar.gz.sha256" -o "${ISTIO_TMPDIR}/istioctl.sha256" && \
    EXPECTED="$(awk '{print $1}' "${ISTIO_TMPDIR}/istioctl.sha256")" && \
    echo "${EXPECTED}  ${ISTIO_TMPDIR}/istioctl.tar.gz" | sha256sum -c - && \
    tar -xzf "${ISTIO_TMPDIR}/istioctl.tar.gz" -C /usr/local/bin istioctl && \
    rm -rf "${ISTIO_TMPDIR}" && \
    istioctl version --remote=false

# Install kyma cli
# https://kyma-project.io/#/cli/user/README?id=install-kyma-cli
RUN KYMA_ARCH="$(uname -m | sed 's/aarch64/arm64/')" && \
    KYMA_TMPDIR="$(mktemp -d)" && \
    curl -fsSL "https://github.com/kyma-project/cli/releases/download/${KYMA_VERSION}/kyma_Linux_${KYMA_ARCH}.tar.gz" -o "${KYMA_TMPDIR}/kyma.tar.gz" && \
    curl -fsSL "https://github.com/kyma-project/cli/releases/download/${KYMA_VERSION}/checksums.txt" -o "${KYMA_TMPDIR}/checksums.txt" && \
    grep "kyma_Linux_${KYMA_ARCH}.tar.gz" "${KYMA_TMPDIR}/checksums.txt" | awk -v f="${KYMA_TMPDIR}/kyma.tar.gz" '{print $1 "  " f}' | sha256sum -c - && \
    tar -xzf "${KYMA_TMPDIR}/kyma.tar.gz" -C /usr/local/bin kyma && \
    rm -rf "${KYMA_TMPDIR}" && \
    kyma version

# Install modulectl
# https://github.com/kyma-project/modulectl?tab=readme-ov-file#installation
RUN VERSION_SUFFIX="$(uname -m | sed -e 's/amd64//' -e 's/x86_64//' -e 's/arm64/-arm/' -e 's/aarch64/-arm/')" && \
    curl -Lv "https://github.com/kyma-project/modulectl/releases/download/${MODULECTL_VERSION}/modulectl-${TARGETOS}${VERSION_SUFFIX}" -o /usr/local/bin/modulectl && \
    chmod +x /usr/local/bin/modulectl && \
    modulectl version

# Install btp-cli
# https://github.com/kyma-project/terraform-module/blob/main/.github/actions/force-delete-sap-btp-subaccount/action.yaml#L31-L34
RUN TMPDIR="$(mktemp -d)" && \
    curl -L "https://tools.hana.ondemand.com/additional/btp-cli-${TARGETOS}-${TARGETARCH}-latest.tar.gz" --cookie "eula_3_2_agreed=tools.hana.ondemand.com/developer-license-3_2.txt" -o "${TMPDIR}/btp.tar.gz" && \
    ls -ls ${TMPDIR} && \
    tar -zxf ${TMPDIR}/btp.tar.gz --strip-components=1 -C /usr/local/bin && \
    rm -f ${TMPDIR}/btp.tar.gz && \
    btp --version

# Install service-manager-cli
# https://github.com/Peripli/service-manager-cli/releases
RUN TMPDIR="$(mktemp -d)" && \
    SMCTL_VERSION=${SMCTL_VERSION} curl -L "https://github.com/Peripli/service-manager-cli/releases/download/${SMCTL_VERSION}/smctl-${SMCTL_VERSION}-${TARGETOS}-${TARGETARCH}.tar.gz" -o "${TMPDIR}/smctl.tar.gz" && \
    tar -xzf "${TMPDIR}/smctl.tar.gz" -C /usr/local/bin && \
    rm -f "${TMPDIR}/smctl.tar.gz" && \
    smctl version

# Upgrade all packages and clean up
RUN apk upgrade --no-cache

# TODO: think about installing packages in expected versions (not latest ones)
