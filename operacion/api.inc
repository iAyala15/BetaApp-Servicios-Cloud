location ^~ /api/ {
    proxy_pass http://beta_api;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_connect_timeout 3s;
    proxy_read_timeout 60s;
    add_header X-BetaApp-Replica $upstream_addr always;
}
location = /salud {
    proxy_pass http://beta_api/actuator/health;
    proxy_set_header Host $host;
    proxy_connect_timeout 3s;
    proxy_read_timeout 5s;
    add_header Cache-Control no-store;
    add_header X-BetaApp-Replica $upstream_addr always;
}
