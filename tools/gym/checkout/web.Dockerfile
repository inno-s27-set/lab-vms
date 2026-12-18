FROM gym-frontend:1 AS build
COPY main.ts /main.ts
RUN ["/bin/esbuild", "/main.ts", "--bundle", "--outfile=/main.js"]

FROM caddy:2.10.2
COPY --from=build /main.js /srv/main.js
COPY Caddyfile /etc/caddy/Caddyfile
