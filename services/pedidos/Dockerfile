# Etapa 1: dependencias de produccion y certificado de RDS
FROM public.ecr.aws/docker/library/node:24-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund
ADD https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem /app/rds-ca.pem
RUN chmod 644 /app/rds-ca.pem

# Etapa 2: imagen final sin npm y sin usuario root
FROM public.ecr.aws/docker/library/node:24-alpine
RUN apk upgrade --no-cache \
 && rm -rf /usr/local/lib/node_modules /usr/local/bin/npm /usr/local/bin/npx
WORKDIR /app
ENV NODE_ENV=production DB_CA_FILE=/app/rds-ca.pem
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/rds-ca.pem ./
COPY src ./src
ARG APP_VERSION=v1.0.0
ENV APP_VERSION=${APP_VERSION}
USER 1000
EXPOSE 3000
CMD ["node", "src/server.js"]
