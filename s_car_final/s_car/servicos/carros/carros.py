from werkzeug.exceptions import HTTPException
from flask import Flask, Response
import mysql.connector as mysql
import json
import os

servico = Flask("carros")


@servico.after_request
def adicionar_cors(resposta):
    resposta.headers["Access-Control-Allow-Origin"] = "*"
    resposta.headers["Access-Control-Allow-Headers"] = "Content-Type"
    resposta.headers["Access-Control-Allow-Methods"] = "GET, POST, DELETE, OPTIONS"
    return resposta

DESCRICAO = "serviço de acesso a carros do S-Car"
VERSAO = "1.0"

SERVIDOR_BANCO = os.environ.get("SERVIDOR_BANCO", "banco")
PORTA_BANCO = int(os.environ.get("PORTA_BANCO", "3306"))
USUARIO_BANCO = os.environ.get("USUARIO_BANCO", "root")
SENHA_BANCO = os.environ.get("SENHA_BANCO", "admin")
NOME_BANCO = os.environ.get("NOME_BANCO", "s_car")

TAMANHO_MAXIMO_PAGINA = 100

# O "id" do carro usado pelo app é o id do feed (feeds.id), como no projeto base.
# nota_media / total_avaliacoes vêm dos comentários (cada comentário tem uma nota de 1 a 10).
SELECT_CARROS = """
SELECT feeds.id as carro_id, DATE_FORMAT(feeds.data, '%Y-%m-%d %H:%i') as data,
marcas.id as marca_id, marcas.nome as nome_marca, marcas.cor as cor_marca,
carros.modelo as nome_carro, carros.descricao, carros.performance, carros.ano, carros.velocidade_maxima,
carros.imagem1, IFNULL(carros.imagem2, '') as imagem2, IFNULL(carros.imagem3, '') as imagem3,
(SELECT CAST(ROUND(AVG(comentarios.nota), 1) AS DOUBLE) FROM comentarios WHERE comentarios.feed = feeds.id) as nota_media,
(SELECT COUNT(*) FROM comentarios WHERE comentarios.feed = feeds.id) as total_avaliacoes
FROM feeds, carros, marcas
WHERE carros.id = feeds.carro
AND marcas.id = carros.marca
"""

def get_conexao_bd():
    conexao = mysql.connect(host = SERVIDOR_BANCO, port = PORTA_BANCO, user = USUARIO_BANCO, password = SENHA_BANCO, database = NOME_BANCO)

    return conexao

def consultar(sql, parametros = (), apenas_um = False):
    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary = True)
    try:
        cursor.execute(sql, parametros)

        return cursor.fetchone() if apenas_um else cursor.fetchall()
    finally:
        cursor.close()
        conexao.close()

def resposta_json(conteudo, status = 200):
    return Response(json.dumps(conteudo), status = status, mimetype = "application/json")

# Texto digitado na busca nunca vira SQL: vai como parâmetro e os curingas do LIKE são escapados.
def escapar_like(texto):
    return texto.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")

@servico.errorhandler(Exception)
def tratar_erro(e):
    if isinstance(e, HTTPException):
        return e

    servico.logger.error(e)

    return resposta_json({"situacao": "erro", "erro": "erro interno no serviço de carros"}, 500)

@servico.get("/")
def get_info():
    return resposta_json({
        "descricao": DESCRICAO,
        "versao": VERSAO
    })

@servico.get("/<int:ultimo_feed>/<int:tamanho_pagina>")
def get_carros(ultimo_feed, tamanho_pagina):
    tamanho_pagina = min(tamanho_pagina, TAMANHO_MAXIMO_PAGINA)

    carros = consultar(
        SELECT_CARROS + """
AND feeds.id > %s
ORDER BY carro_id ASC
LIMIT %s
        """,
        (ultimo_feed, tamanho_pagina)
    )

    return resposta_json(carros)

# Busca por marca, modelo ou ano (sem diferenciar acentos/maiúsculas, como a busca do app).
# Todas as palavras digitadas precisam existir. Ex.: "ferrari 1987", "gol gti".
@servico.get("/<string:nome>/<int:ultimo_feed>/<int:tamanho_pagina>")
def find_carros(nome, ultimo_feed, tamanho_pagina):
    tamanho_pagina = min(tamanho_pagina, TAMANHO_MAXIMO_PAGINA)
    palavras = [p for p in nome.split() if p]

    filtros = ""
    parametros = [ultimo_feed]
    for palavra in palavras:
        filtros += "\nAND CONCAT_WS(' ', marcas.nome, carros.modelo, carros.ano) LIKE %s"
        parametros.append("%" + escapar_like(palavra) + "%")
    parametros.append(tamanho_pagina)

    carros = consultar(
        SELECT_CARROS + """
AND feeds.id > %s""" + filtros + """
ORDER BY carro_id ASC
LIMIT %s
        """,
        tuple(parametros)
    )

    return resposta_json(carros)

@servico.get("/<int:id>")
def find_carro(id):
    carro = consultar(
        SELECT_CARROS + """
AND feeds.id = %s
        """,
        (id,),
        apenas_um = True
    )

    return resposta_json(carro)


if __name__ == "__main__":
    servico.run(host = "0.0.0.0", debug = True)
