# StaffordChess frontend

Vue 3 single-page app for StaffordChess, built with Vite and Pinia, with boards rendered by `vue3-chessboard`.

See the [main README](../README.md) for the full project and how to run everything with Docker Compose.

## Development

```bash
npm install
npm run dev        # http://localhost:5173, talks to the API at http://localhost:8000
npm run build      # production build into dist/
```

`VITE_API_BASE_URL` sets where the API lives. It defaults to `http://localhost:8000` in development. The Docker image builds with `/api`, so requests go through the nginx reverse proxy (`nginx.conf.template`) on the same origin. The proxy also upgrades WebSocket connections.

At container start, the backend address is taken from the `BACKEND_HOST` environment variable. By default this is the Kubernetes service. Docker Compose sets it to `backend:8000`.

## Layout

```
src/
  api/          REST client (fetch wrapper + per-feature modules)
  composables/  useLobbySocket, useGameSocket (WebSocket handling)
  stores/       Pinia stores (auth, game)
  views/        Login, Register, VerifyEmail, Play (lobby), Waiting, Game, GameReview, Profile
  router/       routes + auth guard
```
