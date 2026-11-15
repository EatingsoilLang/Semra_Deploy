#!/bin/sh
# Adapt the prebuilt web server to the container runtime's DNS without modifying images.
set -eu
resolver=${SEMRA_DNS_RESOLVER:-$(awk '$1 == "nameserver" {print $2; exit}' /etc/resolv.conf)}
case "$resolver" in ''|*[!0-9a-fA-F:.]*) echo 'A valid DNS server IP is required.' >&2; exit 1;; esac
case "$resolver" in *:*) resolver="[$resolver]";; esac
sed "s@resolver 127.0.0.11 valid=10s ipv6=off;@resolver $resolver valid=10s ipv6=off;@" \
  /etc/nginx/conf.d/default.conf > /tmp/semra-default.conf
sed 's@include /etc/nginx/conf.d/\*.conf;@include /tmp/semra-default.conf;@' \
  /etc/nginx/nginx.conf > /tmp/semra-nginx.conf
exec nginx -c /tmp/semra-nginx.conf -g 'daemon off;'
