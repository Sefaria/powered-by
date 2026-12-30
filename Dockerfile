# Stage 1: type-check and build the site. Nothing from this stage ships except dist/.
FROM node:22-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY tsconfig.json tsconfig.app.json tsconfig.node.json vite.config.ts index.html ./
COPY public/ public/
COPY src/ src/
RUN npm run build

# Stage 2: static site served by nginx as a non-root user (uid 101), listening on 8080.
FROM nginxinc/nginx-unprivileged:1.30-alpine

USER root
RUN rm -rf /usr/share/nginx/html/*

COPY deploy/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist/ /usr/share/nginx/html/

USER 101
EXPOSE 8080
