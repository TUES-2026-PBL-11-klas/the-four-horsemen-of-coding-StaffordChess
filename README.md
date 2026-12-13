# StaffordChess ♞

[![CI/CD Pipeline](https://github.com/TUES-2026-PBL-11-klas/the-four-horsemen-of-coding-StaffordChess/actions/workflows/pipeline.yaml/badge.svg?branch=updates)](https://github.com/TUES-2026-PBL-11-klas/the-four-horsemen-of-coding-StaffordChess/actions/workflows/pipeline.yaml)
![Python](https://img.shields.io/badge/Python-3.13-3776AB?logo=python&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-009688?logo=fastapi&logoColor=white)
![Vue](https://img.shields.io/badge/Vue-3-4FC08D?logo=vuedotjs&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-EKS-326CE5?logo=kubernetes&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-844FBA?logo=terraform&logoColor=white)
![ArgoCD](https://img.shields.io/badge/GitOps-ArgoCD-EF7B4D?logo=argo&logoColor=white)

A real-time multiplayer chess platform. Players create or join challenges in a live lobby, play timed games against each other over WebSockets, climb an Elo ladder, and review finished games move by move with Stockfish evaluations.

The project was built by a team of four as a school project at TUES. It is deployed to **AWS EKS** with a **GitOps** pipeline: GitHub Actions builds the images, ArgoCD syncs the cluster, and Prometheus, Loki and Grafana provide monitoring.

<!-- TODO: add screenshots to docs/screenshots/ and uncomment
<p align="center">
  <img src="docs/screenshots/game.png" width="48%" alt="Live game" />
  <img src="docs/screenshots/review.png" width="48%" alt="Game review with Stockfish" />
</p>
-->

---

## Features

- **Live lobby:** challenges appear and disappear in real time over a WebSocket.
- **Timed multiplayer games:** chess clocks with increment, draw offers, resignation, and timeouts.
- **Chess engine written from scratch:** board representation, legal move generation (castling, en passant, promotion), check, checkmate and stalemate detection, and FEN parsing. This is the project's own code, not a library.
- **Elo rating system:** K-factor 32, with a rating history chart on the profile page.
- **Game review:** every position of a finished game is evaluated by Stockfish (best move, centipawn score, mate-in-N).
- **Accounts:** registration with email verification codes, bcrypt password hashing, and JWT authentication.

## Tech stack

| Layer              | Technologies                                                                                            |
| ------------------ | ------------------------------------------------------------------------------------------------------- |
| **Backend**        | Python 3.13, FastAPI, WebSockets, SQLAlchemy 2 (async) + asyncpg, Pydantic, python-chess + Stockfish    |
| **Frontend**       | Vue 3, Vite, Pinia, Vue Router, vue3-chessboard, served by nginx                                        |
| **Database**       | PostgreSQL 15 with versioned SQL migrations                                                             |
| **Testing**        | pytest + pytest-asyncio (330+ tests; domain logic and services)                                         |
| **Containers**     | Multi-stage Docker builds, non-root runtime user                                                        |
| **CI/CD**          | GitHub Actions → Docker Hub → GitOps manifest bump → ArgoCD auto-sync                                   |
| **Infrastructure** | Terraform (AWS VPC + EKS, GitHub repo/branch protection, secrets from HashiCorp Vault)                  |
| **Kubernetes**     | ArgoCD _app-of-apps_, External Secrets, StatefulSet for Postgres, migration Job as ArgoCD PostSync hook |
| **Observability**  | Prometheus (custom FastAPI metrics middleware), Loki + Promtail (logs), Grafana                         |
| **Security**       | gitleaks pre-commit hook, no secrets in the repo (Vault → External Secrets → K8s Secrets)               |

## Architecture

```mermaid
flowchart LR
    user([Browser])

    subgraph EKS["AWS EKS cluster"]
        direction LR
        fe["frontend<br/>nginx + Vue SPA"]
        be["backend<br/>FastAPI + Stockfish"]
        db[("PostgreSQL<br/>StatefulSet")]
        subgraph obs["observability"]
            prom[Prometheus]
            loki[Loki]
            graf[Grafana]
            pt[Promtail]
        end
        argo[ArgoCD]
    end

    user -- "HTTP / WebSocket" --> fe
    fe -- "/api/* proxy" --> be
    be --> db
    prom -- "scrape /metrics" --> be
    pt -- "pod logs" --> loki
    graf --> prom & loki
```

### Delivery pipeline

```mermaid
flowchart LR
    dev[git push] --> gha["GitHub Actions<br/>pytest + frontend build"]
    gha --> hub["Docker Hub<br/>images tagged with commit SHA"]
    gha --> bump["commit new image tags<br/>to k8s/ manifests"]
    bump --> argo[ArgoCD detects change]
    argo --> eks[EKS cluster synced]
    vault[(HashiCorp Vault)] -.-> tf[Terraform] -.-> eks
    vault -.-> es[External Secrets] -.-> eks
```

1. Every push and pull request runs the backend test suite and a production build of the frontend (`build-and-test`, a required check on protected branches).
2. On the deployment branch, both images are built and pushed to Docker Hub, tagged with the commit SHA.
3. The pipeline writes the new tags into `k8s/*/deployment.yaml` and commits them back. **Git is the single source of truth.**
4. ArgoCD (app-of-apps pattern) notices the change and syncs every component, then runs the database migration Job as a PostSync hook.

## My role

> I was responsible for **securing the infrastructure of the project and also automating difrent procceses, such as testing, building and deployment** on this project:
>
> - **Infrastructure as code:** Terraform for the AWS VPC and EKS cluster, plus the GitHub repository, branch protection and Actions secrets, all sourced from HashiCorp Vault.
> - **CI/CD:** the GitHub Actions pipeline (tests → image build → GitOps manifest update).
> - **Kubernetes and GitOps:** all manifests under `k8s/`, the ArgoCD app-of-apps setup, External Secrets, the Postgres StatefulSet and the migration Job.
> - **Containerisation:** multi-stage Dockerfiles for backend and frontend, and the nginx reverse proxy with WebSocket upgrade support.
> - **Observability:** Prometheus metrics middleware in the API, plus Prometheus, Loki, Promtail and Grafana deployments.
> - **Security:** secret management end to end, and a gitleaks pre-commit hook.
> - **Local developer experience:** the Docker Compose stack described below.

## Running locally

**Requirements:** Docker with Docker Compose.

```bash
cp .env.example .env
docker compose up --build
```

| URL                        | What                                                            |
| -------------------------- | --------------------------------------------------------------- |
| http://localhost:8080      | The app                                                         |
| http://localhost:8000/docs | Interactive API docs (Swagger)                                  |
| http://localhost:8025      | Mailpit: verification e-mails land here, nothing is really sent |

Register an account (use an address on a real domain, e.g. `@gmail.com`, because the domain is checked via DNS). Then open Mailpit to copy the 6-digit verification code. To play a game, register a second account in a private window.

### Running the tests

```bash
python -m venv .venv && source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements-dev.txt
pytest
```

The tests use an in-memory SQLite database, so they need no running services.

### Frontend dev server (hot reload)

```bash
docker compose up -d postgres mailpit backend
cd frontend && npm install && npm run dev      # http://localhost:5173
```

## Project structure

```
app/
  domain/         chess engine: board, pieces, moves, FEN, clock, results
  services/       business logic (auth, lobby, game sessions, rating, analysis)
  repositories/   database access (SQLAlchemy)
  routers/        REST + WebSocket endpoints
  core/           connection manager, game session manager, Prometheus metrics
frontend/         Vue 3 SPA + nginx config
tests/            pytest suite (domain + services)
k8s/              Kubernetes manifests and ArgoCD applications
terraform/        AWS (VPC, EKS) + GitHub infrastructure
observability-test/  standalone Loki/Promtail/Grafana stack for local experiments
docs/             project documentation (in Bulgarian)
```

## Deploying to the cluster

```bash
cd terraform && terraform init && terraform apply     # needs VAULT_ADDR / VAULT_TOKEN set
aws eks update-kubeconfig --name stafford-chess-cluster --region eu-central-1
kubectl apply -f k8s/ArgoCD_apps/app_of_apps.yaml     # ArgoCD takes over from here
./start_cd.sh                                         # port-forward ArgoCD, Grafana, Prometheus, Loki
```

## License

[MIT](LICENSE)
