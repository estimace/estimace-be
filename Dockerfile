FROM node:24-alpine AS base

# Install dependencies only when needed
FROM base AS deps
WORKDIR /opt/app

COPY package.json ./
COPY yarn.lock ./
# Only what the server runs: no test or build tools in the image.
RUN yarn --frozen-lockfile --production

# Production image, copy all the files and run the app
FROM base
# deploy.sh gives the day of the build (ALPINE_FIXES_DATE). A new value makes
# the engine run the next step again, so the image gets the Alpine security
# fixes of that day and not those of a cached layer.
# The app does not use npm or yarn: leave them out of the running image.
ARG ALPINE_FIXES_DATE=""
RUN echo "Alpine fixes of ${ALPINE_FIXES_DATE:-this build}" \
  && apk upgrade --no-cache \
  && rm -rf /usr/local/lib/node_modules /usr/local/bin/npm /usr/local/bin/npx \
    /usr/local/bin/corepack /usr/local/bin/yarn /usr/local/bin/yarnpkg /opt/yarn-v*
WORKDIR /opt/app

COPY --from=deps /opt/app/node_modules ./node_modules
COPY . .

ARG DB_TYPE=pg
ARG DB_CONNECTION_STRING
ARG AUTH_TOKEN_SEED
ARG PLAYERS_PER_ROOM_LIMIT=30
ARG BG_TASK_GARBAGE_COLLECT_ROOMS_ENABLED=true
ARG ROOM_TTL=2592000000

ENV NODE_ENV=production
ENV DB_TYPE=$DB_TYPE
ENV DB_CONNECTION_STRING=$DB_CONNECTION_STRING
ENV AUTH_TOKEN_SEED=$AUTH_TOKEN_SEED
ENV PLAYERS_PER_ROOM_LIMIT=$PLAYERS_PER_ROOM_LIMIT
ENV ROOM_TTL=$ROOM_TTL
ENV BG_TASK_GARBAGE_COLLECT_ROOMS_ENABLED=$BG_TASK_GARBAGE_COLLECT_ROOMS_ENABLED
# The port of the service in the deployment manifest. Without it the server
# listens on a random port. The image has no .env file (.dockerignore).
ENV PORT=4010

EXPOSE 4010

# The same command as "yarn start", without yarn.
CMD ["node_modules/.bin/tsx", "src/server.ts"]