# Base images are pinned by digest so every build starts from the same bytes.
FROM node:24-trixie-slim@sha256:fc3d17e5f2086c620cceb5410af6a7b1e44e6e3079865fbd991101784c896fe6 AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund

# Distroless: no shell, no package manager, non-root user.
FROM gcr.io/distroless/nodejs24-debian13:nonroot@sha256:5fdb66b60fd1637afb585b529db7d4a3c58df77d6deecae93e6fb918844497fe
WORKDIR /app
ENV NODE_ENV=production
COPY --from=deps /app/node_modules ./node_modules
COPY package.json app.js config.js index.js ./
COPY controllers ./controllers
COPY models ./models
COPY routes ./routes
COPY utils ./utils
COPY scripts ./scripts
USER 65532:65532
EXPOSE 8080
CMD ["index.js"]
