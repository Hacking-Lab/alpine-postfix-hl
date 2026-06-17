# Introduction
run postfix with smtp authentication (sasldb) in a docker container.
with STARTTLS and OpenDKIM support.

# STARTTLS
Repository contains sample key and crt for postfix. Create your own keys with:


```bash
cd root/etc/postfix/certs
openssl req -newkey rsa:4096 -nodes -sha512 -x509 -days 3650 -nodes -out postfix.crt -keyout postfix.key
```

# DKIM
Repository contains sample dkim with selector = `jupiter._domainkey`. Create your own keys with:

```bash
cd root/etc/opendkim/domainkeys/
opendkim-genkey -s jupiter -d hacking-lab.com
```

# SMTP AUTH
Configure SMTP Users in your `docker-compose.yml`. The accounts will be created in the SASLDB. 

```bash
    environment:
      TZ: Europe/Zurich
      # Uncomment to enable debugging messages:
      #LOGXI: '*'
      maildomain: example.test
      smtp_user: alice:change-me-alice,no-reply:change-me-no-reply
```

# MAILDOMAIN
Use the ENV in the `docker-compose.yml` 


# TEST MAIL Port 25
STARTTLS is not supported on port 25
```bash
./smtptest.py -v -n 25 -u alice -p change-me-alice <sender-mail> <recipient-mail> <hostname>
./smtptest.py -v -n 25 -u no-reply -p change-me-no-reply <sender-mail> <recipient-mail> <hostname>
```

or
```bash
apt install swaks
swaks --to <recipient-mail> --from <sender-mail> --server localhost --port 25 
```

# TEST MAIL Port 587
STARTTLS is supported on port 587
```bash
./smtptest.py -v -n 587 -t -u alice -p change-me-alice <sender-mail> <recipient-mail> <hostname>
./smtptest.py -v -n 587 -t -u no-reply -p change-me-no-reply <sender-mail> <recipient-mail> <hostname>
```

or

```bash
swaks --port 587 --tls \
--auth LOGIN --auth-user alice \
--auth-password change-me-alice \
--to <recipient-mail> \
--from <sender-mail> \
--server localhost
```
