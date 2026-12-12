# ---- test stage (not built by default; used by Jenkins: docker build --target test) ----
FROM node:18-slim AS test
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm test

# ---- runtime image (default build target) ----
FROM node:18-slim
WORKDIR /app

COPY package*.json ./
RUN npm install --omit=dev

COPY . .

EXPOSE 8000
CMD ["npm", "start"]
