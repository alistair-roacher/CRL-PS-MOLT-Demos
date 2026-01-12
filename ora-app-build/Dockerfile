FROM python:3.11-slim

WORKDIR /app

RUN apt-get update && apt-get install -y gcc libpq-dev && \
    pip install pip --upgrade && \
    pip install --no-cache-dir sqlalchemy && \
    pip install --no-cache-dir oracledb && \
    pip install --no-cache-dir cx_Oracle && \
    apt-get -y install curl && \
    apt-get -y install zip && \
    apt-get -y install libaio-dev && \ 
    curl -o oraclient.zip https://download.oracle.com/otn_software/linux/instantclient/2326000/instantclient-basic-linux.x64-23.26.0.0.0.zip && \
    unzip -o oraclient.zip && rm *.zip && \
    mkdir /app/instantclient_23_26/lib && \
    ln -s /app/instantclient_23_26/libclntsh.so.23.1 /app/instantclient_23_26/lib/libclntsh.so && \
    ln -s /usr/lib/x86_64-linux-gnu/libaio.so.1t64 /usr/lib/x86_64-linux-gnu/libaio.so.1 && \
    apt-get remove -y gcc && apt-get autoremove -y && rm -rf /var/lib/apt/lists/* 

COPY . /app

ENV ORACLE_HOME=/app/instantclient_23_26 LD_LIBRARY_PATH=/app/instantclient_23_26

ENTRYPOINT ["python", "oracle-example.py"]

