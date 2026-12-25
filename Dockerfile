
FROM nginx:stable-alpine

COPY index.html /usr/share/nginx/html/index.html
COPY styles.css /usr/share/nginx/html/styles.css
COPY app.js /usr/share/nginx/html/app.js
COPY health.json /usr/share/nginx/html/health.json

EXPOSE 80

HEALTHCHECK --interval=30s \
  --timeout=3s \
  --start-period=5s \
  --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1/health.json || exit 1
