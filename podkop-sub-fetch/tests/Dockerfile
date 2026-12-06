# TODO: Find out proper way to setup test env (why ucode-utest not found?)
# FROM openwrt/rootfs:x86_64-25.12.6
# RUN apk update && apk add ucode-utest

FROM openwrt/rootfs:x86_64-v25.12.6


ADD https://github.com/ucode-lang/utest/archive/refs/tags/v1.5.2.tar.gz /tmp/utest.tar.gz

RUN tar -xzf /tmp/utest.tar.gz -C /tmp && \
    mkdir -p /usr/bin /usr/share/ucode && \
    cp /tmp/utest-1.5.2/src/utest.sh /usr/bin/utest && \
    chmod 755 /usr/bin/utest && \
    cp /tmp/utest-1.5.2/src/utest.uc /usr/share/ucode/ && \
    chmod 644 /usr/share/ucode/utest.uc && \
    cp -r /tmp/utest-1.5.2/src/utest /usr/share/ucode/ && \
    rm -rf /tmp/utest.tar.gz /tmp/utest-1.5.2


WORKDIR /app
ADD ../src ./src/
ADD ../tests ./tests/

#CMD ["ls", "/app/tests"]
CMD ["utest",  "-c", "/app/tests/utest.config.uc", "-l", "/app/src", "/app/tests/unit"]