FROM python:3.12-slim-bookworm AS base
RUN apt-get update && apt-get install -y --no-install-recommends openssh-client openssh-server && rm -rf /var/lib/apt/lists/*

FROM base AS node
RUN useradd --create-home --shell /bin/bash lab \
    && install -d -o lab -g lab /home/lab/site \
    && mkdir -p /run/sshd
COPY scripts/sshd_config /etc/ssh/lab_sshd_config
COPY scripts/start-node.sh /usr/local/bin/start-node
# Tolerate CRLF from Windows checkouts or ZIP copies.
RUN sed -i 's/\r$//' /usr/local/bin/start-node /etc/ssh/lab_sshd_config
ENTRYPOINT ["sh", "/usr/local/bin/start-node"]

FROM base AS controller
RUN pip install --no-cache-dir ansible-core==2.20.10
WORKDIR /lab
COPY ansible.cfg inventory.ini site.yml ./
COPY roles/ roles/
COPY scripts/init-keys.sh /usr/local/bin/init-keys
COPY tests/ tests/
RUN sed -i 's/\r$//' /usr/local/bin/init-keys /lab/tests/smoke.sh /lab/tests/verify_http.py /lab/ansible.cfg /lab/inventory.ini /lab/site.yml /lab/roles/web/tasks/main.yml /lab/roles/web/templates/index.html.j2
CMD ["ansible-playbook", "site.yml"]
