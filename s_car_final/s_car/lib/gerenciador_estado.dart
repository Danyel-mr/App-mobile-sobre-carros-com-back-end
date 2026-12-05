import 'package:flutter/material.dart';
import 'package:s_car/api/servicos.dart';
import 'package:s_car/usuario.dart';

enum EmExibicao { telaCarros, telaDetalhes }

class GerenciadorEstado extends ChangeNotifier {
  final ServicoCarros _servicoCarros = ServicoCarros();
  final ServicoComentarios _servicoComentarios = ServicoComentarios();
  final ServicoNotas _servicoNotas = ServicoNotas();

  EmExibicao _exibicao = EmExibicao.telaCarros;
  EmExibicao get exibicao => _exibicao;
  int _idCarro = -1;
  int get idCarro => _idCarro;
  Usuario? _usuario;
  Usuario? get usuario => _usuario;

  // Texto da barra de pesquisa (mantido ao voltar da tela de detalhes).
  String filtro = '';

  // Lista de carros já carregada (lazy-loading). Guardada aqui para que, ao
  // voltar da tela de detalhes, as páginas já baixadas e a posição da rolagem
  // não sejam perdidas.
  List<dynamic> carrosCarregados = [];
  int ultimoIdCarros = 0;
  bool fimDaListaCarros = false;
  double posicaoRolagemCarros = 0;

  final Map<int, List<dynamic>> _comentariosPorCarro = {};
  final Map<int, Map<String, dynamic>> _notasPorCarro = {};
  final Set<int> _carregando = {};
  final Set<int> _carregandoMais = {};
  // Carros cujos comentários já foram todos carregados (não há próxima página).
  final Set<int> _comentariosCompletos = {};

  // ---------------------------------------------------------------- carros

  // Busca UMA página de carros no back-end (lazy-loading).
  // Primeira página: ultimoId = 0. As seguintes: id do último carro recebido.
  // A pesquisa (filtro) é feita no servidor, no MySQL.
  Future<List<dynamic>> buscarCarros({String? busca, int ultimoId = 0}) async {
    final carros = await _servicoCarros.getCarros(
      filtro: busca ?? filtro,
      ultimoId: ultimoId,
    );
    for (final carro in carros) {
      final id = carro['_id'] as int;
      _notasPorCarro[id] = {
        'media': carro['nota_media'],
        'quantidade': carro['total_avaliacoes'],
      };
    }
    return carros;
  }

  Future<Map<String, dynamic>?> buscarCarro(int id) async {
    final carro = await _servicoCarros.getCarro(id);
    if (carro != null) {
      _notasPorCarro[id] = {
        'media': carro['nota_media'],
        'quantidade': carro['total_avaliacoes'],
      };
    }
    return carro;
  }

  // ------------------------------------------------------------ navegação

  void exibirCarros() {
    _exibicao = EmExibicao.telaCarros;
    notifyListeners();
  }

  void exibirDetalhes(int idCarro) {
    _exibicao = EmExibicao.telaDetalhes;
    _idCarro = idCarro;
    notifyListeners();
  }

  void login(Usuario? usuario) {
    _usuario = usuario;
    notifyListeners();
  }

  void logout() {
    _usuario = null;
    notifyListeners();
  }

  // ----------------------------------------------------------- comentários

  // Carrega a PRIMEIRA página de comentários do carro e a nota média.
  Future<void> carregarComentarios([int? idCarro]) async {
    final id = idCarro ?? _idCarro;
    if (id < 0 || _carregando.contains(id)) return;
    _carregando.add(id);
    try {
      final resultados = await Future.wait([
        _servicoComentarios.getComentarios(id),
        _servicoNotas.getNotas(id),
      ]);
      final primeiraPagina = resultados[0] as List<dynamic>;
      _comentariosPorCarro[id] = primeiraPagina;
      _notasPorCarro[id] = resultados[1] as Map<String, dynamic>;
      if (primeiraPagina.length < TAMANHO_PAGINA_COMENTARIOS) {
        _comentariosCompletos.add(id);
      } else {
        _comentariosCompletos.remove(id);
      }
    } finally {
      _carregando.remove(id);
      notifyListeners();
    }
  }

  // Ainda existem comentários no servidor que não foram carregados?
  bool temMaisComentarios(int idCarro) =>
      _comentariosPorCarro.containsKey(idCarro) &&
      !_comentariosCompletos.contains(idCarro);

  // Lazy-loading: carrega a PRÓXIMA página (comentários mais antigos que o
  // último já carregado) e acrescenta à lista.
  Future<void> carregarMaisComentarios(int idCarro) async {
    final atuais = _comentariosPorCarro[idCarro];
    if (atuais == null ||
        atuais.isEmpty ||
        !temMaisComentarios(idCarro) ||
        _carregando.contains(idCarro) ||
        _carregandoMais.contains(idCarro)) {
      return;
    }
    _carregandoMais.add(idCarro);
    try {
      final proxima = await _servicoComentarios.getComentarios(
        idCarro,
        ultimoId: atuais.last['_id'] as int,
      );
      // Se a lista foi recarregada enquanto esperávamos, descarta esta página.
      if (identical(_comentariosPorCarro[idCarro], atuais)) {
        atuais.addAll(proxima);
        if (proxima.length < TAMANHO_PAGINA_COMENTARIOS) {
          _comentariosCompletos.add(idCarro);
        }
      }
    } finally {
      _carregandoMais.remove(idCarro);
      notifyListeners();
    }
  }

  List<dynamic> comentariosDoCarro(int idCarro) =>
      List<dynamic>.from(_comentariosPorCarro[idCarro] ?? []);
  int totalAvaliacoes(int idCarro) =>
      (_notasPorCarro[idCarro]?['quantidade'] as num?)?.toInt() ??
      _comentariosPorCarro[idCarro]?.length ??
      0;
  double? notaMedia(int idCarro) =>
      (_notasPorCarro[idCarro]?['media'] as num?)?.toDouble();

  Future<bool> adicionarComentario(
    int idCarro,
    String conteudo,
    int nota,
  ) async {
    if (_usuario == null || nota < 1 || nota > 10) return false;
    try {
      await _servicoComentarios.adicionar(idCarro, _usuario!, nota, conteudo);
      _comentariosPorCarro.remove(idCarro);
      _notasPorCarro.remove(idCarro);
      await carregarComentarios(idCarro);
      return true;
    } catch (e) {
      debugPrint('Erro ao salvar comentário: $e');
      return false;
    }
  }

  // Apaga o comentário no servidor (banco de dados). true = apagou.
  Future<bool> removerComentario(int idComentario) async {
    try {
      await _servicoComentarios.remover(idComentario);
      return true;
    } catch (e) {
      debugPrint('Erro ao remover comentário: $e');
      return false;
    }
  }

  // Tira o comentário (já apagado no servidor) da lista exibida.
  // É síncrono de propósito: o Dismissible exige que o item saia da árvore
  // imediatamente após o onDismissed.
  void removerComentarioDaLista(int idComentario, int idCarro) {
    final lista = _comentariosPorCarro[idCarro];
    lista?.removeWhere((c) => c['_id'] == idComentario);
    notifyListeners();

    // Esvaziou a página, mas ainda há comentários no servidor: recarrega.
    if (lista != null &&
        lista.isEmpty &&
        !_comentariosCompletos.contains(idCarro)) {
      carregarComentarios(idCarro).catchError((erro) {
        debugPrint('Erro ao recarregar comentários: $erro');
      });
    }
  }

  // Consulta a nota média e a quantidade de avaliações no serviço de notas.
  Future<void> atualizarNotas(int idCarro) async {
    try {
      _notasPorCarro[idCarro] = await _servicoNotas.getNotas(idCarro);
    } catch (e) {
      debugPrint('Erro ao atualizar notas: $e');
    }
    notifyListeners();
  }
}

late GerenciadorEstado estadoApp;
