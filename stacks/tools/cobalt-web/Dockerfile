# The cobalt web page has no official image: build its static files from source and serve them with nginx.
# Keep COBALT_COMMIT on the commit of the pinned API image (GET /api/ shows it under "git").
FROM node:22.21.1-alpine AS build
ARG COBALT_COMMIT=a636575b09de1fc55d9b8cd98cac88f5f2f16b42
ARG WEB_DEFAULT_API
RUN apk add --no-cache git && corepack enable
WORKDIR /src
# A real clone, not an archive: the build reads version info from .git.
RUN git init -q . && git remote add origin https://github.com/imputnet/cobalt.git \
 && git fetch -q --depth 1 origin "$COBALT_COMMIT" && git checkout -q FETCH_HEAD
RUN pnpm install --frozen-lockfile --filter "@imput/cobalt-web..."
RUN test -n "$WEB_DEFAULT_API" && cd web && WEB_DEFAULT_API="$WEB_DEFAULT_API" pnpm run build

FROM nginx:1.29.3-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/web/build /usr/share/nginx/html
