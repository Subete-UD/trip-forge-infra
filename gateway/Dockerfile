# syntax=docker/dockerfile:1
FROM node:22-alpine
WORKDIR /app

COPY --from=cluster package.json package-lock.json ./
RUN npm ci --omit=dev

COPY --from=cluster contratos ./contratos
COPY --from=cluster gateway/generar-config.js ./gateway/
COPY configurar-local.js ./gateway/

CMD ["node", "gateway/configurar-local.js"]
