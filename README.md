# Kubernetes DevOps Portfolio

One app (Nginx frontend, Node.js API, PostgreSQL, Redis) taken from Docker Compose to a local
kind cluster, then to AWS with Terraform. This repo currently covers Projects 1 and 2.

## Prerequisites (Ubuntu on WSL2)
- Docker Engine running in WSL: `sudo service docker start`, and `docker ps` works without sudo
  (`sudo usermod -aG docker $USER`, then reopen the terminal).
- kubectl, kind, helm: `./scripts/install-tools-wsl.sh`
- Keep this repo in the Linux filesystem (for example `~/projects`), not under `/mnt/c`. It is much faster.
- Port 80 must be free (Project 2).

## Project 1: Docker Compose
```
cp .env.example .env      # set POSTGRES_PASSWORD
docker compose up --build -d
```
Open http://localhost:8080 in your Windows browser (WSL2 forwards localhost).

## Project 2: kind
```
./scripts/kind-up.sh
./scripts/build-and-load.sh
./scripts/deploy.sh
```
Open http://app.localtest.me. If your network blocks that name, test with
`curl -H "Host: app.localtest.me" http://localhost/api/stats` or add
`127.0.0.1 app.localtest.me` to your Windows hosts file.

Cleanup: `./scripts/teardown.sh` (app only) or `./scripts/kind-down.sh` (whole cluster).
Run `docker compose down` before Project 2 if Compose is still up (they do not conflict, but save RAM).

See `docs/` for architecture, decisions and per-project checklists.
