FROM nginx:1.27-alpine

RUN rm -f /etc/nginx/conf.d/default.conf && \
    mkdir -p /etc/nginx/certs

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY certs/sienna.crt /etc/nginx/certs/sienna.crt
COPY certs/sienna.key /etc/nginx/certs/sienna.key

RUN chown -R nginx:nginx /var/cache/nginx /var/run /var/log/nginx /etc/nginx/certs && \
    chmod -R 750 /var/cache/nginx /var/run /var/log/nginx && \
    chmod 644 /etc/nginx/certs/sienna.crt && \
    chmod 640 /etc/nginx/certs/sienna.key

USER nginx

EXPOSE 80 443

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD wget --no-check-certificate --quiet --tries=1 --spider https://127.0.0.1:443/ || exit 1

CMD ["nginx", "-g", "daemon off;"]
