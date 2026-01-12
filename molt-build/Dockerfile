FROM ubuntu:latest

WORKDIR /molt

RUN apt-get -y update && apt-get -y install curl && apt-get -y install zip && \
    apt-get -y install libaio-dev && apt-get -y install vim && \
    ln -s /usr/lib/x86_64-linux-gnu/libaio.so.1t64 /usr/lib/x86_64-linux-gnu/libaio.so.1 && \
    curl -o molt.tgz https://molt.cockroachdb.com/molt/cli/molt-latest.linux-amd64-oracle.tgz && \
    tar xf molt.tgz && \
    curl -o cockroach-sql.tgz https://binaries.cockroachdb.com/cockroach-sql-v25.3.4.linux-amd64.tgz && \
    tar xf cockroach-sql.tgz && \
    mv cockroach-sql-*/cockroach-sql . && \
    curl -o oraclient.zip https://download.oracle.com/otn_software/linux/instantclient/2326000/instantclient-basic-linux.x64-23.26.0.0.0.zip && \
    unzip -o oraclient.zip && \
    curl -o sqlplus.zip https://download.oracle.com/otn_software/linux/instantclient/2326000/instantclient-sqlplus-linux.x64-23.26.0.0.0.zip && \
    unzip -o sqlplus.zip && \
    rm *.tgz *.zip

COPY . /molt    
RUN chmod +x *.sh source target

ENV ORACLE_HOME=/molt/instantclient_23_26 LD_LIBRARY_PATH=/molt/instantclient_23_26 \ 
    PATH=/molt:/molt/instantclient_23_26:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

ENTRYPOINT ["/usr/bin/bash", "-l"]
