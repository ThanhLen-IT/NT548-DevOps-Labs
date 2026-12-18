# Jenkins LTS + Docker CLI + buildx (dùng docker.sock của EC2) + kubectl + Node.js 24 + SonarScanner cho pipeline Câu 3
FROM jenkins/jenkins:lts-jdk21

USER root

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl gnupg \
  && install -m 0755 -d /etc/apt/keyrings \
  && curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc \
  && chmod a+r /etc/apt/keyrings/docker.asc \
  && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
     > /etc/apt/sources.list.d/docker.list \
  && curl -fsSL https://deb.nodesource.com/setup_24.x | bash - \
  && apt-get install -y --no-install-recommends docker-ce-cli docker-buildx-plugin nodejs \
  && rm -rf /var/lib/apt/lists/*

RUN ARCH="$(dpkg --print-architecture)" \
  && KUBECTL_VERSION="$(curl -fsSL https://dl.k8s.io/release/stable.txt)" \
  && curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl" \
  && chmod 0755 /usr/local/bin/kubectl

USER jenkins

COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# Cài sẵn SonarScanner để không phụ thuộc danh mục công cụ tải tự động của Jenkins.
# Đặt sau bước cài plugin để khi đổi phiên bản scanner không phải tải lại plugin.
# Khai báo trong Manage Jenkins > Tools: SONAR_RUNNER_HOME = /opt/sonar-scanner
ARG SONAR_SCANNER_VERSION=7.3.0.5189
ARG SONAR_SCANNER_SHA256=a251d0793cb6bd889e4fd30299bb5dc4e07433e57133b16fc227aca98f8d2c2d
USER root
RUN curl -fsSLo /tmp/scanner.zip "https://binaries.sonarsource.com/Distribution/sonar-scanner-cli/sonar-scanner-cli-${SONAR_SCANNER_VERSION}.zip" \
  && echo "${SONAR_SCANNER_SHA256}  /tmp/scanner.zip" | sha256sum -c - \
  && unzip -q /tmp/scanner.zip -d /opt \
  && ln -s "/opt/sonar-scanner-${SONAR_SCANNER_VERSION}" /opt/sonar-scanner \
  && rm /tmp/scanner.zip
USER jenkins
