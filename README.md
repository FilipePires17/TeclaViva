# TeclaViva

Aplicativo gratuito de autoaprendizado para piano e teclado, focado em prática diária curta (5 a 15 minutos), feedback em tempo real (microfone acústico ou MIDI), exercícios visuais interativos e gamificação em português.

> **Status do projeto:** Fase 4 — Polimento e Beta (concluída — MVP pronto para testes beta).

## Documentação

- [Documentação Completa do Projeto](docs/DOCUMENTACAO_COMPLETA.md) — conceito, stack tecnológica, arquitetura de gamificação, roadmap do MVP (em fases), roteiro de estudos teóricos, panorama de concorrentes e estratégias de monetização.
- [Guia de Polimento, Testes Beta e Publicação](docs/BETA_E_PUBLICACAO.md) — protocolo de beta com iniciantes, latência Android e checklists Google Play / TestFlight / Back-end.

## Estrutura de Pastas

```text
tecla-viva/
├── README.md
├── docker-compose.yml           # PostgreSQL 16 + Redis 7 para desenvolvimento local
├── docs/
│   └── DOCUMENTACAO_COMPLETA.md
├── app/                         # Front-end mobile/web (Flutter + Drift + MIDI + FFI/YIN + Practice Engine)
├── backend/                     # API principal (Node.js + Fastify + TypeScript + PostgreSQL)
├── native-audio/                # Motor DSP em C++17 (detector de pitch YIN com ABI C/FFI)
└── services/
    └── music-pipeline/          # Microsserviço auxiliar (Python / FastAPI) — próxima etapa
```

## Como rodar localmente

### Testar o app agora (sem precisar subir banco/API)

```bash
cd app
flutter pub get
flutter run -d chrome    # abre a tela Praticar no navegador com teclado virtual
```

### 1. Infraestrutura (PostgreSQL e Redis)

```bash
docker compose up -d
```

### 2. Back-end (Node.js + Fastify + TypeScript)

```bash
cd backend
npm install
npm run db:migrate   # cria as tabelas e popula as 3 lições iniciais
npm run dev          # inicia a API em http://localhost:3000
npm test             # executa os testes da API (Vitest, sem depender do Docker)
```

### 3. Motor DSP em C++ (`native-audio/`)

A biblioteca `tecla_dsp` é compilada automaticamente nos builds Android via `externalNativeBuild` (CMake) em `app/android/app/build.gradle.kts`.

### 4. App Flutter (`app/`)

```bash
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run
```
