from werkzeug.exceptions import HTTPException
from flask import Flask, Response, request
import mysql.connector as mysql
import json
import os

servico = Flask("comentarios")


@servico.after_request
def adicionar_cors(resposta):
    resposta.headers["Access-Control-Allow-Origin"] = "*"
    resposta.headers["Access-Control-Allow-Headers"] = "Content-Type"
    resposta.headers["Access-Control-Allow-Methods"] = "GET, POST, DELETE, OPTIONS"
    return resposta

DESCRICAO = "serviço de listagem e cadastro de comentários com nota de 1 a 10"
VERSAO = "1.0"

SERVIDOR_BANCO = os.environ.get("SERVIDOR_BANCO", "banco")
PORTA_BANCO = int(os.environ.get("PORTA_BANCO", "3306"))
USUARIO_BANCO = os.environ.get("USUARIO_BANCO", "root")
SENHA_BANCO = os.environ.get("SENHA_BANCO", "admin")
NOME_BANCO = os.environ.get("NOME_BANCO", "s_car")

TAMANHO_MAXIMO_PAGINA = 100

def get_conexao_bd():
    conexao = mysql.connect(host = SERVIDOR_BANCO, port = PORTA_BANCO, user = USUARIO_BANCO, password = SENHA_BANCO, database = NOME_BANCO)

    return conexao

def resposta_json(conteudo, status = 200):
    return Response(json.dumps(conteudo), status = status, mimetype = "application/json")

def resposta_situacao(status, erro = ""):
    return resposta_json({"situacao": "ok" if status < 400 else "erro", "erro": erro}, status)

@servico.errorhandler(Exception)
def tratar_erro(e):
    if isinstance(e, HTTPException):
        return e

    servico.logger.error(e)

    return resposta_situacao(500, "erro interno no serviço de comentários")

@servico.get("/info")
def get_info():
    return resposta_json({
        "descricao": DESCRICAO,
        "versao": VERSAO
    })

@servico.get("/<int:feed>/<int:ultimo_comentario>/<int:tamanho_pagina>")
def get_comentarios(feed, ultimo_comentario, tamanho_pagina):
    tamanho_pagina = min(tamanho_pagina, TAMANHO_MAXIMO_PAGINA)
    comentarios = []

    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary = True)
    cursor.execute(
        """
SELECT id as comentario_id, feed as carro_id, comentario, nota, nome, conta, DATE_FORMAT(data, '%Y-%m-%d %H:%i') as data
FROM comentarios
WHERE feed = %s
AND id < %s
ORDER BY comentario_id DESC, data DESC
LIMIT %s
        """,
        (feed, ultimo_comentario, tamanho_pagina)
    )
    comentarios = cursor.fetchall()

    cursor.close()
    conexao.close()

    return resposta_json(comentarios)

# Corpo (JSON): {"nota": 1..10, "nome": "...", "conta": "email", "comentario": "..."}
# Comentário e nota são obrigatórios, como no app.
@servico.post("/<int:feed>")
def adicionar_comentario(feed):
    dados = request.get_json(silent = True)
    if not isinstance(dados, dict):
        return resposta_situacao(400, "corpo da requisição deve ser um JSON")

    nota = dados.get("nota")
    comentario = dados.get("comentario")
    conta = dados.get("conta")
    nome = dados.get("nome")

    if isinstance(nota, bool) or not isinstance(nota, int) or nota < 1 or nota > 10:
        return resposta_situacao(400, "a nota deve ser um número inteiro de 1 a 10")
    if not isinstance(comentario, str) or not comentario.strip():
        return resposta_situacao(400, "o comentário é obrigatório")
    if len(comentario.strip()) > 510:
        return resposta_situacao(400, "o comentário deve ter no máximo 510 caracteres")
    if not isinstance(conta, str) or not conta.strip() or len(conta) > 255:
        return resposta_situacao(400, "a conta (e-mail) do usuário é obrigatória")
    if nome is not None and (not isinstance(nome, str) or len(nome) > 255):
        return resposta_situacao(400, "nome inválido")

    resultado = resposta_situacao(201)

    conexao = get_conexao_bd()
    cursor = conexao.cursor()
    try:
        cursor.execute("SELECT id FROM feeds WHERE id = %s", (feed,))
        if cursor.fetchone() is None:
            resultado = resposta_situacao(404, "carro não encontrado")
        else:
            cursor.execute(
                """
INSERT INTO comentarios(feed, nome, conta, comentario, nota, data) VALUES(%s, %s, %s, %s, %s, NOW())
                """,
                (feed, (nome or "").strip() or None, conta.strip(), comentario.strip(), nota)
            )

            conexao.commit()

            resultado = resposta_json({"situacao": "ok", "erro": "", "comentario_id": cursor.lastrowid}, 201)
    except Exception as e:
        conexao.rollback()
        resultado = resposta_situacao(500, "erro adicionando o comentário")

        servico.logger.error(e)

    cursor.close()
    conexao.close()

    return resultado


@servico.delete("/<int:comentario_id>")
def remover_comentario(comentario_id):
    resultado = resposta_situacao(200)

    conexao = get_conexao_bd()
    cursor = conexao.cursor()
    try:
        cursor.execute(
            """
DELETE FROM comentarios WHERE id = %s
            """,
            (comentario_id,)
        )
        conexao.commit()

        if cursor.rowcount == 0:
            resultado = resposta_situacao(404, "comentário não encontrado")
    except Exception as e:
        conexao.rollback()
        resultado = resposta_situacao(500, "erro removendo o comentário")

        servico.logger.error(e)

    cursor.close()
    conexao.close()

    return resultado

if __name__ == "__main__":
    servico.run(host = "0.0.0.0", debug = True)
