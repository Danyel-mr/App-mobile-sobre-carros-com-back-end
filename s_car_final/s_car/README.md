# S-Car

Aplicativo mobile (Flutter) que lista carros famosos de marcas conhecidas, mostrando **marca, modelo,
ano de fabricação, velocidade máxima, performance e descrição**. Usuários logados podem **comentar e
dar uma nota de 1 a 10** a cada carro.

Os dados **não ficam mais em arquivos JSON no app**: vêm de **serviços web (Flask) que rodam em
containers Docker** e consultam um banco **MySQL**, também em container. As fotos são servidas por um
container **nginx**.

## Arquitetura

```
                        ┌───────────── containers Docker ─────────────┐
 App Flutter ──HTTP──►  │ carros      (Flask)  :5001 ─┐               │
 (lib/api/servicos.dart)│ comentarios (Flask)  :5002 ─┼─► banco MySQL │ :5004
                        │ notas       (Flask)  :5003 ─┘   (s_car)     │
                        │ arquivos    (nginx)  :5005  (fotos)         │
                        └─────────────────────────────────────────────┘
```

Um serviço = um container. Banco de dados e servidor de arquivos também têm seu próprio container.

## Funcionalidades

- **Lista de carros** em grade, com marca, modelo, ano, velocidade máxima e nota média.
- **Lazy-loading:** a lista busca 6 carros por vez e carrega mais ao rolar até o fim.
- **Barra de pesquisa** por marca, modelo ou ano (sem diferenciar acentos/maiúsculas); a busca é feita no banco.
- **Puxar para atualizar** (limpa a pesquisa e recarrega).
- **Login simples:** um toque no botão de entrar; o próprio app fornece o usuário (sem usuário e senha).
- **Detalhes do carro:** foto, velocidade, performance, ano, descrição e nota média.
- **Comentário + nota (1 a 10):** só para usuário logado; ficam gravados no MySQL.
- **Lazy-loading dos comentários:** 3 por vez, ao rolar a tela de detalhes.
- **Apagar o próprio comentário** (arrastar para a esquerda e confirmar).
- **Compartilhar** o carro.

## Como executar

### 1. Back-end (Docker)

```bash
cd servicos
docker compose up -d --build
```

Na primeira vez o MySQL leva de 30 a 60 s para criar o banco a partir de `servicos/s_car.sql`.
Teste: `http://localhost:5001/0/6` (primeira página de carros).

### 2. Aplicativo (Flutter)

```bash
flutter pub get
flutter run                                              # emulador Android (usa http://10.0.2.2)
flutter run --dart-define=API_HOST=http://192.168.0.10   # celular físico (IP do PC na mesma rede)
flutter run -d chrome                                    # Flutter Web (usa http://localhost)
```

Em celular físico, libere as portas 5001, 5002, 5003 e 5005 no firewall do PC.

## Estrutura do repositório

```
lib/
  main.dart                  # app, Provider e navegação por estado
  usuario.dart, autenticador.dart
  gerenciador_estado.dart    # estado do app + regras de lazy-loading e comentários
  api/servicos.dart          # cliente HTTP dos serviços (carros, comentários, notas, fotos)
  telas/carros.dart          # lista, pesquisa e lazy-loading
  telas/detalhes.dart        # detalhes, comentários e notas
  componentes/               # cartões e widgets reutilizáveis
servicos/                    # BACK-END
  docker-compose.yml         # 5 containers: carros, comentarios, notas, banco, arquivos
  s_car.sql                  # criação e carga do banco MySQL
  carros/ comentarios/ notas/  # código dos serviços Flask
  dockerfiles/               # imagens Python e nginx
  imagens/                   # fotos dos carros (servidas pelo nginx)
```

Documentação completa dos endpoints: [`servicos/README.md`](servicos/README.md).

## Tecnologias

Flutter/Dart (`provider`, `http`, `toast`, `share_plus`, `page_view_dot_indicator`, `intl`) ·
Python/Flask · MySQL 8 · nginx · Docker Compose.
