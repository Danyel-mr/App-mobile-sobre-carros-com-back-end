// ignore_for_file: constant_identifier_names
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:s_car/usuario.dart';

// Endereço do PC onde rodam os containers Docker.
// Padrão: emulador Android = 10.0.2.2 (Flutter Web = localhost).
// Celular físico: informe o IP do PC com --dart-define=API_HOST=http://192.168.0.10
const URL_SERVICOS = String.fromEnvironment(
  'API_HOST',
  defaultValue: kIsWeb ? 'http://localhost' : 'http://10.0.2.2',
);
const URL_CARROS = '$URL_SERVICOS:5001';
const URL_COMENTARIOS = '$URL_SERVICOS:5002';
const URL_NOTAS = '$URL_SERVICOS:5003';
const URL_ARQUIVOS = '$URL_SERVICOS:5005';
const int ULTIMO_COMENTARIO_INICIAL = 9007199254740991;

// LAZY-LOADING: o app pede ao back-end apenas uma "página" por vez.
// Carros: 6 por página (a próxima é pedida ao rolar a lista até o fim).
// Comentários: 3 por página (a próxima é pedida ao rolar a tela de detalhes até o fim).
const int TAMANHO_PAGINA_CARROS = 6;
const int TAMANHO_PAGINA_COMENTARIOS = 3;

dynamic _decodificar(http.Response resposta) =>
    jsonDecode(utf8.decode(resposta.bodyBytes));

// Adapta o formato retornado pelo banco ao formato já utilizado pelos widgets.
Map<String, dynamic> adaptarCarro(Map<String, dynamic> c) {
  final imagens = <String>[
    c['imagem1']?.toString() ?? '',
    c['imagem2']?.toString() ?? '',
    c['imagem3']?.toString() ?? '',
  ];
  return {
    '_id': c['carro_id'],
    'brand': {
      '_id': c['marca_id'],
      'name': c['nome_marca'] ?? '',
      'color': c['cor_marca'] ?? '#808080',
    },
    'car': {
      'name': c['nome_carro'] ?? '',
      'description': c['descricao'] ?? '',
      'performance': c['performance'] ?? '',
      'year': c['ano'] ?? 0,
      'topSpeed': c['velocidade_maxima'] ?? 0,
      'blobs': imagens
          .where((i) => i.isNotEmpty)
          .map((i) => {'file': i})
          .toList(),
    },
    'nota_media': c['nota_media'],
    'total_avaliacoes': c['total_avaliacoes'] ?? 0,
  };
}

Map<String, dynamic> adaptarComentario(Map<String, dynamic> c) => {
  '_id': c['comentario_id'],
  'carId': c['carro_id'],
  'user': {
    'userId': 0,
    'email': c['conta'] ?? '',
    'name': c['nome'] ?? 'Usuário',
  },
  'datetime': c['data'],
  'rating': c['nota'],
  'content': c['comentario'],
};

class ServicoCarros {
  Future<List<dynamic>> getCarros({
    String filtro = '',
    int ultimoId = 0,
    int tamanhoPagina = TAMANHO_PAGINA_CARROS,
  }) async {
    final texto = filtro.trim();
    final caminho = texto.isEmpty
        ? '$URL_CARROS/$ultimoId/$tamanhoPagina'
        : '$URL_CARROS/${Uri.encodeComponent(texto)}/$ultimoId/$tamanhoPagina';
    final resposta = await http
        .get(Uri.parse(caminho))
        .timeout(const Duration(seconds: 15));
    if (resposta.statusCode != 200)
      throw Exception(
        'Falha ao carregar carros (${resposta.statusCode}): ${resposta.body}',
      );
    final dados = _decodificar(resposta) as List;
    return dados
        .map((e) => adaptarCarro(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>?> getCarro(int id) async {
    final resposta = await http
        .get(Uri.parse('$URL_CARROS/$id'))
        .timeout(const Duration(seconds: 15));
    if (resposta.statusCode != 200)
      throw Exception('Falha ao carregar carro (${resposta.statusCode})');
    final dado = _decodificar(resposta);
    return dado == null ? null : adaptarCarro(Map<String, dynamic>.from(dado));
  }
}

class ServicoComentarios {
  Future<List<dynamic>> getComentarios(
    int idCarro, {
    int ultimoId = ULTIMO_COMENTARIO_INICIAL,
    int tamanhoPagina = TAMANHO_PAGINA_COMENTARIOS,
  }) async {
    final resposta = await http
        .get(Uri.parse('$URL_COMENTARIOS/$idCarro/$ultimoId/$tamanhoPagina'))
        .timeout(const Duration(seconds: 15));
    if (resposta.statusCode != 200)
      throw Exception('Falha ao carregar comentários (${resposta.statusCode})');
    return (_decodificar(resposta) as List)
        .map((e) => adaptarComentario(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<int?> adicionar(
    int idCarro,
    Usuario usuario,
    int nota,
    String comentario,
  ) async {
    final resposta = await http
        .post(
          Uri.parse('$URL_COMENTARIOS/$idCarro'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'nota': nota,
            'nome': usuario.nome,
            'conta': usuario.email,
            'comentario': comentario,
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (resposta.statusCode != 201)
      throw Exception('Não foi possível salvar comentário: ${resposta.body}');
    final dados = _decodificar(resposta) as Map<String, dynamic>;
    return dados['comentario_id'] as int?;
  }

  Future<void> remover(int idComentario) async {
    final resposta = await http
        .delete(Uri.parse('$URL_COMENTARIOS/$idComentario'))
        .timeout(const Duration(seconds: 15));
    if (resposta.statusCode != 200)
      throw Exception(
        'Não foi possível remover comentário (${resposta.statusCode})',
      );
  }
}

class ServicoNotas {
  Future<Map<String, dynamic>> getNotas(int idCarro) async {
    final resposta = await http
        .get(Uri.parse('$URL_NOTAS/$idCarro'))
        .timeout(const Duration(seconds: 15));
    if (resposta.statusCode != 200)
      throw Exception('Falha ao consultar notas (${resposta.statusCode})');
    return Map<String, dynamic>.from(_decodificar(resposta));
  }
}

String formatarURLArquivo(String arquivo) =>
    '$URL_ARQUIVOS/${Uri.encodeComponent(arquivo)}';
