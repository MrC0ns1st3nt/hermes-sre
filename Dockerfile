FROM python:3.12-slim

# System tools useful for SRE/DevOps work
RUN apt-get update && apt-get install -y \
    curl wget git jq yq unzip \
    openssh-client dnsutils iputils-ping \
    vim nano less \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# Install AWS CLI v2
RUN curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip \
    && unzip /tmp/awscliv2.zip -d /tmp \
    && /tmp/aws/install \
    && rm -rf /tmp/awscliv2.zip /tmp/aws

# Install kubectl
RUN curl -Lo /usr/local/bin/kubectl \
    "https://dl.k8s.io/release/$(curl -sSL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" \
    && chmod +x /usr/local/bin/kubectl

# Install Helm
RUN curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Install Hermes Agent
RUN pip install --no-cache-dir hermes-agent

# Create working directory
WORKDIR /workspace

# Hermes home inside the container
ENV HERMES_HOME=/hermes-data

# Entrypoint: run hermes in interactive mode or pass-through
ENTRYPOINT ["hermes"]
CMD ["chat"]
