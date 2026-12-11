# ------------------------------------------------------------
# Build our own hawkbit image with Java 21, and adding arm64 support.
# ------------------------------------------------------------
FROM registry.access.redhat.com/ubi10/openjdk-21-runtime:1.24-25

ARG GIT_COMMIT=unknown

LABEL git-commit=$GIT_COMMIT

# The ubi10 image no longer sets LANG; keep UTF-8 file name encoding for artifacts as on ubi9
ENV HAWKBIT_VERSION=1.0.4 \
    HAWKBIT_HOME=/opt/hawkbit \
    LANG=C.utf8

EXPOSE 8080

COPY KEY .

# Needed for install
# The ubi10 image ships curl but no longer includes wget or gpg
USER root
RUN set -x \
    && microdnf -y install --nodocs gnupg2 \
    && gpg --import KEY \
    && useradd --uid 1001 --home-dir $HAWKBIT_HOME --create-home --shell /sbin/nologin hawkbit \
    && mkdir -p $HAWKBIT_HOME/artifactrepo \
    && cd $HAWKBIT_HOME \
    && curl -fsSL -o hawkbit-update-server.jar https://repo1.maven.org/maven2/org/eclipse/hawkbit/hawkbit-update-server/$HAWKBIT_VERSION/hawkbit-update-server-$HAWKBIT_VERSION.jar \
    && curl -fsSL -o hawkbit-update-server.jar.asc https://repo1.maven.org/maven2/org/eclipse/hawkbit/hawkbit-update-server/$HAWKBIT_VERSION/hawkbit-update-server-$HAWKBIT_VERSION.jar.asc \
    && gpg --batch --verify hawkbit-update-server.jar.asc hawkbit-update-server.jar \
    && chown -R hawkbit:root $HAWKBIT_HOME \
    && chmod -R g=u $HAWKBIT_HOME \
    && microdnf clean all


WORKDIR $HAWKBIT_HOME
USER hawkbit
ENTRYPOINT ["java", "-Xms768m", "-Xmx768m", "-XX:MaxMetaspaceSize=250m", "-XX:MetaspaceSize=250m", "-Xss300K", "-XX:+UseG1GC", "-XX:+UseStringDeduplication", "-XX:+UseCompressedOops", "-XX:+HeapDumpOnOutOfMemoryError", "-jar", "hawkbit-update-server.jar"]
