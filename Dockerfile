FROM flink:1.19.3-java17

# Download Paimon JARs and S3 filesystem plugin
ARG PAIMON_VERSION=1.2.0
ARG CDC_VERSION=3.0.1
ARG FLINK_VERSION=1.19.3
RUN set -eux; \
    curl -L -o /opt/flink/lib/paimon-flink-1.19-${PAIMON_VERSION}.jar \
      https://repo1.maven.org/maven2/org/apache/paimon/paimon-flink-1.19/${PAIMON_VERSION}/paimon-flink-1.19-${PAIMON_VERSION}.jar; \
    curl -L -o /opt/flink/lib/paimon-s3-${PAIMON_VERSION}.jar \
      https://repo1.maven.org/maven2/org/apache/paimon/paimon-s3/${PAIMON_VERSION}/paimon-s3-${PAIMON_VERSION}.jar; \
    curl -L -o /opt/flink/lib/flink-shaded-hadoop-2-uber-2.8.3-10.0.jar \
      https://repo1.maven.org/maven2/org/apache/flink/flink-shaded-hadoop-2-uber/2.8.3-10.0/flink-shaded-hadoop-2-uber-2.8.3-10.0.jar; \
    curl -L -o /opt/flink/lib/flink-sql-connector-mysql-cdc-${CDC_VERSION}.jar \
      https://repo1.maven.org/maven2/com/ververica/flink-sql-connector-mysql-cdc/${CDC_VERSION}/flink-sql-connector-mysql-cdc-${CDC_VERSION}.jar

# Create S3 filesystem plugin directory and download plugin
RUN mkdir -p /opt/flink/plugins/s3-fs-hadoop && \
    curl -L -o /opt/flink/plugins/s3-fs-hadoop/flink-s3-fs-hadoop-${FLINK_VERSION}.jar \
      https://repo1.maven.org/maven2/org/apache/flink/flink-s3-fs-hadoop/${FLINK_VERSION}/flink-s3-fs-hadoop-${FLINK_VERSION}.jar

# Set proper ownership
RUN chown flink:flink /opt/flink/lib/*.jar

# Verify JARs were downloaded
RUN ls -la /opt/flink/lib/paimon-* /opt/flink/lib/flink-shaded-hadoop-* /opt/flink/lib/flink-sql-connector-*