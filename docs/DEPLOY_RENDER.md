# Deploy do Back-end no Render (Guia Rápido)

Este repositório já está pronto para subir no **Render** usando o arquivo `render.yaml` (Blueprint). Ele cria automaticamente:
- **`teclaviva-db`** — Banco PostgreSQL (plano gratuito).
- **`teclaviva-api`** — API Node.js/Fastify em Docker (plano gratuito, com HTTPS automático e migração automática no início).

## Passo a passo

1. Acesse [dashboard.render.com](https://dashboard.render.com) e entre com sua conta do **GitHub**.
2. Clique em **New +** → **Blueprint**.
3. Selecione o repositório **`FilipePires17/TeclaViva`**.
4. Dê um nome para o Blueprint (ex.: `teclaviva`) e clique em **Apply**.
5. Aguarde o deploy finalizar (alguns minutos na primeira vez). O Render vai:
   - Criar o banco `teclaviva-db`.
   - Gerar um `JWT_SECRET` aleatório forte automaticamente.
   - Rodar `node dist/db/migrate.js` (cria as tabelas e popula as 9 lições iniciais).
   - Subir a API em `https://teclaviva-api-xxxx.onrender.com`.

## Como validar

Abra no navegador:

```text
https://SEU-SERVICO.onrender.com/health
```

A resposta esperada é:

```json
{
  "status": "ok",
  "service": "tecla-viva-api",
  "database": "ok"
}
```

## Como conectar o app TeclaViva

No app, vá em **Trilha** → ícone de **Conta** → **Servidor da API**, cole a URL `https://SEU-SERVICO.onrender.com` e toque em **Salvar URL**.

> **Lembrete:** no plano gratuito do Render, o servidor dorme após ~15 min sem uso e leva cerca de 30–50 s para responder na primeira requisição.

## Migração futura para o Railway

Como usamos `backend/Dockerfile` + PostgreSQL padrão:
1. Crie um novo projeto no Railway conectado ao mesmo repositório GitHub (usando `backend/Dockerfile`).
2. Copie o **mesmo `JWT_SECRET`** do Render para não deslogar usuários existentes.
3. Exporte o banco do Render (`pg_dump`) e importe no Railway (`psql`).
