FROM alpine:3
RUN apk add --no-cache openssh
WORKDIR /opt
COPY mikrotik-backup-tool.sh .
CMD ["./mikrotik-backup-tool.sh"]
