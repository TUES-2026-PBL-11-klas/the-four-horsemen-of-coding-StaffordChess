FROM node:20-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
# The browser talks to the backend through nginx's /api/ proxy (same origin),
# so the API base URL is relative by default. Override at build time if needed.
ARG VITE_API_BASE_URL=/api
ENV VITE_API_BASE_URL=${VITE_API_BASE_URL}
RUN npm run build

FROM nginx:alpine
# The official nginx image runs envsubst on /etc/nginx/templates/*.template at
# startup, so the backend address can be changed per environment.
ENV BACKEND_HOST=stafford-chess-backend-service.backend.svc.cluster.local:8000
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
