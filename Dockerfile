FROM hackinglab/alpine-base-hl:latest@sha256:cb19da6ac69c4d43068cb11b1d33b2d0831cf2f1bb833faf44565f2db5cc5aef
LABEL maintainer="Ivan Buetler <ivan.buetler@hacking-lab.com>"

# Add the files
ADD root /

RUN apk upgrade --no-cache && apk add --no-cache \
        vim \
        cyrus-sasl cyrus-sasl-crammd5 cyrus-sasl-digestmd5 cyrus-sasl-login cyrus-sasl-ntlm postfix \
        openssl opendkim opendkim-utils syslog-ng ca-certificates tzdata musl musl-utils

# Expose the ports for postfix
EXPOSE 25 587
