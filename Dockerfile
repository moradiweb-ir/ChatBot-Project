FROM node:22-alpine AS base

# Set working directory
WORKDIR /app

# Install dependencies only when needed
FROM base AS deps

# Install OS deps if needed (e.g. for node-gyp). Kept minimal for now.
RUN apk add --no-cache libc6-compat

COPY package.json package-lock.json* ./
RUN npm ci --omit=dev

# Rebuild the source code only when needed
FROM base AS builder

COPY package.json package-lock.json* ./
RUN npm ci

COPY . .

# Set Next.js telemetry off in build
ENV NEXT_TELEMETRY_DISABLED=1

RUN npm run build

# Production image, copy all the files you need
FROM base AS runner

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1

WORKDIR /app

RUN addgroup -S nodejs && adduser -S nextjs -G nodejs

# You only need the output of the build and production deps
COPY --from=deps /app/node_modules ./node_modules
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public 2>/dev/null || true
COPY --from=builder /app/package.json ./package.json
COPY --from=builder /app/next.config.* ./ 
COPY --from=builder /app/tsconfig.json ./tsconfig.json 2>/dev/null || true

USER nextjs

EXPOSE 3000

CMD ["npm", "start"]


