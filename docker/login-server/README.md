# login-server do VinOT

O serviço `login` do compose (`docker/docker-compose.override.yml`) usa a imagem local `vinot/login-server:local`.
Ela **não** vem do Docker Hub: é o upstream [opentibiabr/login-server](https://github.com/opentibiabr/login-server)
num commit fixo, mais os patches de `patches/`, compilado pelo `docker/Dockerfile` do próprio upstream.

```bash
docker/login-server/build.sh                 # clona o commit fixo, aplica os patches, gera vinot/login-server:local
cd docker && docker compose up -d --no-deps login   # recria só o login; otbr-server-1 continua no ar
```

`docker image inspect vinot/login-server:local --format '{{json .Config.Labels}}'` mostra o commit e os patches da imagem.

## Patches

| Patch | O que faz |
|---|---|
| `0001-seguranca-login.patch` | Uma linha por tentativa de login (`POST /`, `/login`, `/login.php` com `type=login`), lida pelo vigia de segurança do homelab-monitor via `docker logs`. |

Formato (crua no stdout, sem timestamp nem cor):

```
SEGURANCA_LOGIN resultado=<ok|falha|bloqueio> ip=<IP ou -> conta=<mascarada ou -> rota=/login servico=otbr_login
```

- `ok`: login aceito. `falha`: conta/senha errada (LS-3). `bloqueio`: 429 do limite por IP.
- `ip`: endereço TCP do cliente (não confia em `X-Forwarded-For`; não há proxy na frente da porta 8080).
- `conta`: 2 primeiros caracteres + `***` + `@domínio` se for e-mail; caracteres fora de `[A-Za-z0-9._:+-]` viram `_`. Senha e token nunca são escritos.
- Não geram linha: erros internos (banco, gRPC fora; já saem como `ERROR`) e as outras requisições do client (`eventschedule`, `boostedcreature`...).
- gRPC (porta 9090, só `127.0.0.1`): é o backend que o próprio HTTP chama; registrar lá duplicaria cada tentativa e não há IP do cliente. Fica sem linha.

## Mudar o código

A fonte com o patch fica como ramo local `vinot/seguranca-login` em `~/GitHub/login-server` (o `origin` é o upstream, sem permissão de envio).
Para um patch novo: commit nesse ramo, `git format-patch -1 -o docker/login-server/patches/` aqui, renumere e rode `build.sh`.
Testes: `docker run --rm -v "$PWD":/src -w /src golang:1.22-alpine go test ./src/api/... ./src/logger` na fonte
(o pacote `src/database` não compila os testes em ARM por causa do `bou.ke/monkey`; já era assim no upstream).
