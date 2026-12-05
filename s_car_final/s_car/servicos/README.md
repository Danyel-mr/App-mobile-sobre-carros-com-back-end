# S-Car - serviços (back end)

Mesma arquitetura do projeto de referência (microsserviços Flask + MySQL + nginx em Docker),
trocando `produtos/likes` por `carros` e **`notas`** (nota de 1 a 10).

```
Flutter ──► carros      (Flask)  :5001 ─┐
        ──► comentarios (Flask)  :5002 ─┼──► banco (MySQL)  :5004  (banco "s_car")
        ──► notas       (Flask)  :5003 ─┘
        ──► arquivos    (nginx)  :5005   (fotos dos carros)
```

## Como subir

```bash
cd servicos
docker compose up -d --build
```

Na primeira vez o MySQL leva cerca de 30 a 60 s para criar o banco a partir do `s_car.sql`
(só roda se a pasta `dados/` estiver vazia). Para recriar o banco do zero:
`docker compose down`, apagar o conteúdo de `dados/` e subir de novo.

Teste rápido: `curl http://localhost:5001/0/4`

## Endereços para o app (`lib/api/servicos.dart`)

| Onde o app roda | URL base |
|---|---|
| Emulador Android (padrão do app) | `http://10.0.2.2` |
| Flutter Web / Desktop (padrão do app na web) | `http://localhost` |
| Celular físico | `http://<IP do seu PC na rede>`, passado com `--dart-define=API_HOST=http://<IP>` |

Portas: carros `5001`, comentários `5002`, notas `5003`, arquivos `5005`.

## Lazy-loading (paginação)

Os serviços entregam as listas em "páginas" (paginação por cursor, sem `OFFSET`):

| Lista | Rota | Cursor | Tamanho de página no app |
|---|---|---|---|
| Carros | `GET :5001/<ultimo_carro_id>/<tamanho>` | começa em `0`; depois o `carro_id` do último recebido | 6 |
| Carros (busca) | `GET :5001/<texto>/<ultimo_carro_id>/<tamanho>` | idem | 6 |
| Comentários | `GET :5002/<carro_id>/<ultimo_comentario_id>/<tamanho>` | começa em um número enorme; depois o `comentario_id` do último recebido | 3 |

O app pede a próxima página quando o usuário rola a lista até perto do fim. Uma página com menos
itens do que o tamanho pedido indica que acabaram os dados.

## Banco de dados (`s_car.sql`)

| Tabela | Colunas | Observação |
|---|---|---|
| `marcas` | id, nome, cor | `cor` é a cor da marca (`#RRGGBB`) usada no avatar do app |
| `carros` | id, modelo, descricao, performance, ano, velocidade_maxima, imagem1, imagem2?, imagem3?, marca (FK) | |
| `feeds` | id, data, carro (FK) | o app usa o **id do feed** como id do carro (como no projeto base) |
| `comentarios` | id, comentario, **nota**, feed (FK), nome, conta, data | `nota` de 1 a 10, validada também no banco (`CHECK`) |

Já vem com os mesmos dados do app: 18 marcas, 20 carros e 61 comentários com nota.
A tabela `likes` do projeto base foi substituída pela coluna `comentarios.nota`:
a nota é dada junto com o comentário e a média é calculada a partir dela.
O `.sql` também pode ser executado direto no MySQL (`mysql -u root -p < s_car.sql`).

## O que o app faz → qual endpoint usar

| No app | Requisição |
|---|---|
| Listar carros (marca, modelo, ano, velocidade, nota média) | `GET :5001/<ultimo_id>/<tamanho_pagina>` |
| Barra de pesquisa (marca, modelo ou ano) | `GET :5001/<texto>/<ultimo_id>/<tamanho_pagina>` |
| Tela de detalhes (descrição, performance, imagens...) | `GET :5001/<id>` |
| Comentários e notas do carro | `GET :5002/<id>/<ultimo_comentario>/<tamanho_pagina>` |
| Comentar com nota (usuário logado) | `POST :5002/<id>` |
| Apagar o próprio comentário | `DELETE :5002/<comentario_id>` |
| Nota média e quantidade de avaliações | `GET :5003/<id>` |
| Foto do carro | `GET :5005/<imagem1>` |

O login continua sendo local no app (`Autenticador`): o app envia `nome` e `conta` (e-mail) ao comentar.

### carros (:5001)

- `GET /` informações do serviço.
- `GET /<ultimo_feed>/<tamanho_pagina>` lista paginada (começar com `0`; máximo 100 por página).
- `GET /<texto>/<ultimo_feed>/<tamanho_pagina>` busca. Ignora acentos e maiúsculas; todas as
  palavras digitadas precisam existir em marca, modelo ou ano (ex.: `ferrari 1987`).
- `GET /<id>` um carro (devolve `null` se não existir, como no projeto de referência).

Cada carro:

```json
{
  "carro_id": 1, "data": "2026-01-01 12:00",
  "marca_id": 1, "nome_marca": "Ferrari", "cor_marca": "#D40000",
  "nome_carro": "F40", "descricao": "...", "performance": "V8 2.9 biturbo de 478 cv; ...",
  "ano": 1987, "velocidade_maxima": 324,
  "imagem1": "ferrari_f40.jpeg", "imagem2": "", "imagem3": "",
  "nota_media": 9.7, "total_avaliacoes": 3
}
```

`nota_media` é `null` e `total_avaliacoes` é `0` quando o carro ainda não tem avaliações.

### comentarios (:5002)

- `GET /info` informações do serviço.
- `GET /<feed>/<ultimo_comentario>/<tamanho_pagina>` mais novos primeiro. Na primeira página use
  `9223372036854775807` como `ultimo_comentario`. Cada item:
  `comentario_id, carro_id, comentario, nota, nome, conta, data`.
- `POST /<feed>` com corpo JSON (nota e comentário são obrigatórios, como no app):

  ```json
  { "nota": 8, "nome": "Carlos Andrade", "conta": "carlos.andrade@s-car.com", "comentario": "Muito bom!" }
  ```

  Respostas: `201 {"situacao":"ok","erro":"","comentario_id":62}`, `400` (nota fora de 1 a 10 ou não
  inteira, comentário vazio ou com mais de 510 caracteres, conta ausente) ou `404` (carro inexistente).
  O corpo é JSON (e não a URL) para que `/`, `?`, `%` e aspas no comentário não quebrem a requisição.
- `DELETE /<comentario_id>` → `200` ou `404`.

### notas (:5003)

- `GET /` informações do serviço.
- `GET /<feed>` → `{"media": 9.7, "quantidade": 3}` (`media` é `null` se não há notas).

## Observações

- Datas em horário de Brasília (UTC-3): o MySQL sobe com `--default-time-zone=-03:00`.
- As fotos ficam em `imagens/` com nomes simples (sem espaços/acentos) e o banco guarda só o nome do arquivo.
- Todas as consultas usam parâmetros (sem SQL montado por texto), então a busca e os comentários
  não permitem injeção de SQL.
- Como no projeto de referência, não há autenticação no servidor: quem identifica o usuário é o
  e-mail enviado pelo app, e `DELETE` não confere o dono do comentário (o app só oferece apagar os próprios).
- Configuração do banco (servidor, usuário, senha e nome) no topo de cada `.py`, com os mesmos
  valores do projeto base (`banco` / `root` / `admin` / `s_car`); podem ser trocados por variáveis de ambiente.
- Os serviços enviam cabeçalhos CORS (`Access-Control-Allow-*`), o que permite testar o app também no Flutter Web.
- Os serviços rodam com `debug=True`, como no projeto de referência (uso em desenvolvimento).
