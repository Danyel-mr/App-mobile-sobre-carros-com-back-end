from werkzeug.exceptions import HTTPException
from flask import Flask, Response
import mysql.connector as mysql
import json
import os

servico = Flask("notas")


@servico.after_request
def adicionar_cors(resposta):
    resposta.headers["Access-Control-Allow-Origin"] = "*"
    resposta.headers["Access-Control-Allow-Headers"] = "Content-Type"
    resposta.headers["Access-Control-Allow-Methods"] = "GET, POST, DELETE, OPTIONS"
    return resposta

DESCRICAO = "serviço de consulta das notas (1 a 10) dos carros"
VERSAO = "1.0"

SERVIDOR_BANCO = os.environ.get("SERVIDOR_BANCO", "banco")
PORTA_BANCO = int(os.environ.get("PORTA_BANCO", "3306"))
USUARIO_BANCO = os.environ.get("USUARIO_BANCO", "root")
SENHA_BANCO = os.environ.get("SENHA_BANCO", "admin")
NOME_BANCO = os.environ.get("NOME_BANCO", "s_car")

def get_conexao_bd():
    conexao = mysql.connect(host = SERVIDOR_BANCO, port = PORTA_BANCO, user = USUARIO_BANCO, password = SENHA_BANCO, database = NOME_BANCO)

    return conexao

def resposta_json(conteudo, status = 200):
    return Response(json.dumps(conteudo), status = status, mimetype = "application/json")

@servico.errorhandler(Exception)
def tratar_erro(e):
    if isinstance(e, HTTPException):
        return e

    servico.logger.error(e)

    return resposta_json({"situacao": "erro", "erro": "erro interno no serviço de notas"}, 500)

@servico.get("/")
def get_info():
    return resposta_json({
        "descricao": DESCRICAO,
        "versao": VERSAO
    })

# A nota é gravada junto com o comentário (serviço de comentários).
# Este serviço devolve a média (ou null, se não há avaliações) e a quantidade de notas do carro.
@servico.get("/<int:feed>")
def get_notas_por_feed(feed):
    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary = True)
    cursor.execute(
        """
SELECT CAST(ROUND(AVG(nota), 1) AS DOUBLE) as media, COUNT(*) as quantidade
FROM comentarios
WHERE comentarios.feed = %s
        """,
        (feed,)
    )
    notas = cursor.fetchone()

    cursor.close()
    conexao.close()

    return resposta_json({"media": notas["media"], "quantidade": notas["quantidade"]})


if __name__ == "__main__":
    servico.run(host = "0.0.0.0", debug = True)
