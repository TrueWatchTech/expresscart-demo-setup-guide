FROM node:18-alpine
WORKDIR /app
RUN sed -i 's/https/http/g' /etc/apk/repositories && \
    apk add --no-cache make gcc g++ python3 py3-pip bash
COPY package.json package-lock.json ./
RUN npm config set registry http://registry.npmjs.org/ && \
    npm config set strict-ssl false && \
    npm install && \
    apk del make gcc g++ python3 py3-pip && \
    rm -rf /root/.npm /tmp/*
COPY . .
EXPOSE 1111
ENTRYPOINT ["npm", "start"]
