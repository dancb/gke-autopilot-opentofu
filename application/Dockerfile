FROM node:22-alpine

WORKDIR /usr/src/app

# Dependencies first, so this layer is cached until the lock file changes.
COPY package*.json ./
RUN npm ci --omit=dev

COPY index.js ./

# The base image ships with an unprivileged "node" user.
USER node

EXPOSE 8080
CMD ["node", "index.js"]
