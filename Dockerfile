FROM caddy:2.11.9-alpine

COPY Caddyfile .env.example /etc/caddy/
COPY entrypoint.sh /usr/local/bin/mcp-gateway

CMD ["mcp-gateway"]
