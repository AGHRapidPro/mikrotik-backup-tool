FROM alpine:3
RUN apk add --no-cache openssh
WORKDIR /opt
COPY mikrotik-backup-tool.sh .
ENV ROUTER_USERNAME=admin
ENV PRIVATE_KEY_PATH=private.key
ENV ROUTER_HOSTNAME=198.168.88.1
ENV ROUTER=MikroTik
CMD ["./mikrotik-backup-tool.sh"]
