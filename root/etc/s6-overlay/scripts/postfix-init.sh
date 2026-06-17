#!/command/with-contenv bash

set -euo pipefail

echo "configuring system"

: "${maildomain:?maildomain environment variable is required}"
: "${smtp_user:?smtp_user environment variable is required}"

mapfile -t cert_files < <(find /etc/postfix/certs -type f -iname '*.crt' | sort)
mapfile -t key_files < <(find /etc/postfix/certs -type f -iname '*.key' | sort)
mapfile -t dkim_private_files < <(find /etc/opendkim/domainkeys -type f -iname '*.private' | sort)

############
# POSTFIX DOMAIN CONFIG
postconf -e "myhostname=$maildomain"
postconf -F '*/*/chroot = n'

############
# SASL SUPPORT FOR CLIENTS
# The following options set parameters needed by Postfix to enable
# Cyrus-SASL support for authentication of mail clients.
############
# /etc/postfix/main.cf
postconf -e smtpd_sasl_auth_enable=yes
postconf -e broken_sasl_auth_clients=yes
postconf -e cyrus_sasl_config_path=/etc/postfix/sasl
postconf -e smtpd_recipient_restrictions=permit_sasl_authenticated,reject_unauth_destination

install -d -m 755 /etc/postfix/sasl
if [ -f /etc/sasl2/smtpd.conf ]; then
  install -m 644 /etc/sasl2/smtpd.conf /etc/postfix/sasl/smtpd.conf
fi

# sasldb2
while IFS=':' read -r _user _pwd; do
  if [ -z "$_user" ] || [ -z "$_pwd" ]; then
    echo "Invalid smtp_user entry. Expected user:password." >&2
    exit 1
  fi
  printf '%s\n' "$_pwd" | saslpasswd2 -p -c -u "$maildomain" "$_user"
done < <(printf '%s\n' "$smtp_user" | tr ',' '\n')
chown postfix /etc/sasl2/sasldb2

############
# Enable TLS
############
if [ "${#cert_files[@]}" -gt 0 ] && [ "${#key_files[@]}" -gt 0 ]; then
  # /etc/postfix/main.cf
  postconf -e "smtpd_tls_cert_file=${cert_files[0]}"
  postconf -e "smtpd_tls_key_file=${key_files[0]}"
  chmod 400 /etc/postfix/certs/*.*
  # /etc/postfix/master.cf
  postconf -M submission/inet="submission   inet   n   -   n   -   -   smtpd"
  postconf -P "submission/inet/syslog_name=postfix/submission"
  postconf -P "submission/inet/smtpd_tls_security_level=encrypt"
  postconf -P "submission/inet/smtpd_sasl_auth_enable=yes"
  postconf -P "submission/inet/milter_macro_daemon_name=ORIGINATING"
  postconf -P "submission/inet/smtpd_recipient_restrictions=permit_sasl_authenticated,reject_unauth_destination"
fi

#############
#  opendkim
#############


# /etc/postfix/main.cf
postconf -e milter_protocol=2
postconf -e milter_default_action=accept
postconf -e smtpd_milters=inet:localhost:12301
postconf -e non_smtpd_milters=inet:localhost:12301

if [ "${#dkim_private_files[@]}" -eq 0 ]; then
  echo "No DKIM private key found in /etc/opendkim/domainkeys." >&2
  exit 1
fi

cat > /etc/opendkim/TrustedHosts <<EOF
127.0.0.1
localhost
192.168.0.1/24
152.96.14.0/24
152.96.15.0/24

*.$maildomain
EOF

echo "Setup KeyTable"
cat > /etc/opendkim/KeyTable <<EOF
jupiter._domainkey.$maildomain $maildomain:jupiter:${dkim_private_files[0]}
EOF
cat > /etc/opendkim/SigningTable <<EOF
*@$maildomain jupiter._domainkey.$maildomain
EOF


chown opendkim:opendkim "${dkim_private_files[@]}"
chmod 400 "${dkim_private_files[@]}"


newaliases
