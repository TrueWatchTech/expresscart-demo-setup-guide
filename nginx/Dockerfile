#FROM nginx:1.21.6
FROM nginx:1.29.1
RUN rm /etc/nginx/conf.d/default.conf
#COPY nginx.conf /etc/nginx/nginx.conf
COPY ./ngx_http_datadog_module.so /tmp/ngx_http_datadog_module.so
COPY ./instrument-nginx-datadog.sh /usr/local/bin/instrument-nginx-datadog.sh
RUN chmod +x /usr/local/bin/instrument-nginx-datadog.sh \
    && /usr/local/bin/instrument-nginx-datadog.sh \
    && rm -f /tmp/ngx_http_datadog_module.so
