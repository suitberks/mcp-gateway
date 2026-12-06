#!/bin/sh
# Refuses to start while a variable from .env.example is empty: an empty token
# would turn its matcher into "Bearer " and let a bare header through.
for name in $(sed -n 's/^\([A-Z_]*\)=.*/\1/p' /etc/caddy/.env.example); do
	if [ -z "$(printenv "$name")" ]; then
		echo "mcp-gateway: $name is empty, refusing to start" >&2
		exit 1
	fi
done
exec caddy run --config /etc/caddy/Caddyfile --adapter caddyfile
