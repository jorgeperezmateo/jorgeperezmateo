FROM python:3.12-slim-bookworm AS base
RUN apt-get update && apt-get install -y --no-install-recommends openssh-client openssh-server && rm -rf /var/lib/apt/lists/*

FROM base AS node
RUN useradd --create-home --shell /bin/bash lab \
    && install -d -o lab -g lab /home/lab/site \
    && mkdir -p /run/sshd
COPY scripts/sshd_config /etc/ssh/lab_sshd_config
COPY scripts/start-node.sh /usr/local/bin/start-node
ENTRYPOINT ["sh", "/usr/local/bin/start-node"]

FROM base AS controller
RUN pip install --no-cache-dir ansible-core==2.20.10
WORKDIR /lab
COPY ansible.cfg inventory.ini site.yml ./
COPY roles/ roles/
COPY scripts/init-keys.sh /usr/local/bin/init-keys
COPY tests/ tests/
CMD ["ansible-playbook", "site.yml"]
