# ---- test stage (not built by default; used by Jenkins: docker build --target test) ----
FROM node:22-slim AS test
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm test

# ---- runtime image (default build target) ----
FROM node:22-slim
ENV NODE_ENV=production
WORKDIR /app

# Reproducible install of production dependencies only
COPY package*.json ./
RUN npm ci --omit=dev && npm cache clean --force

COPY --chown=node:node . .

# Do not run the app as root
USER node

EXPOSE 8000

# Healthy only when the API answers AND MongoDB is connected (see GET /api/health)
HEALTHCHECK --interval=15s --timeout=5s --start-period=20s --retries=5 \
  CMD ["node", "-e", "fetch('http://127.0.0.1:'+(process.env.PORT||8000)+'/api/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"]

CMD ["node", "server.js"]
