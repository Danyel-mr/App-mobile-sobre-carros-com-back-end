import 'dart:async';

import 'package:flutter/material.dart';
import 'package:s_car/api/servicos.dart';
import 'package:s_car/autenticador.dart';
import 'package:s_car/componentes/cartao_carro.dart';
import 'package:s_car/gerenciador_estado.dart';
import 'package:s_car/usuario.dart';
import 'package:toast/toast.dart';

class Carros extends StatefulWidget {
  const Carros({super.key});

  @override
  State<StatefulWidget> createState() => _CarrosState();
}

class _CarrosState extends State<Carros> {
  // Carros recebidos até agora (acumulados página a página).
  List<dynamic> _carros = [];

  // Lazy-loading: id do último carro recebido (cursor da próxima página).
  int _ultimoId = 0;
  bool _fimDaLista = false;

  bool _carregandoCarros = false; // 1ª página (tela cheia)
  bool _carregandoMais = false; // páginas seguintes (indicador no rodapé)
  bool _falhou = false;

  // Cada nova pesquisa/atualização incrementa a versão; respostas de buscas
  // antigas (que chegam atrasadas) são descartadas.
  int _versaoBusca = 0;
  Timer? _esperaDigitacao;

  final TextEditingController _controladorFiltro = TextEditingController();
  late final ScrollController _controladorRolagem;

  @override
  void initState() {
    super.initState();

    ToastContext().init(context);

    _controladorFiltro.text = estadoApp.filtro;

    _controladorRolagem = ScrollController(
      initialScrollOffset: estadoApp.posicaoRolagemCarros,
    );
    _controladorRolagem.addListener(_aoRolar);

    if (estadoApp.carrosCarregados.isNotEmpty) {
      // Voltando da tela de detalhes: reaproveita as páginas já carregadas.
      _carros = List<dynamic>.from(estadoApp.carrosCarregados);
      _ultimoId = estadoApp.ultimoIdCarros;
      _fimDaLista = estadoApp.fimDaListaCarros;
    } else {
      _carregarCarros(reiniciar: true);
    }
  }

  @override
  void dispose() {
    _esperaDigitacao?.cancel();
    _controladorRolagem.dispose();
    _controladorFiltro.dispose();

    super.dispose();
  }

  void _aoRolar() {
    estadoApp.posicaoRolagemCarros = _controladorRolagem.position.pixels;

    _verificarFimDaLista();
  }

  // LAZY-LOADING: quando faltam menos de 300 px para o fim da lista,
  // pede ao back-end a próxima página de carros.
  void _verificarFimDaLista() {
    if (!_controladorRolagem.hasClients) return;

    final posicao = _controladorRolagem.position;
    if (!posicao.hasContentDimensions) return;

    if (posicao.pixels >= posicao.maxScrollExtent - 300) {
      _carregarCarros();
    }
  }

  void _salvarNoEstado() {
    estadoApp.carrosCarregados = List<dynamic>.from(_carros);
    estadoApp.ultimoIdCarros = _ultimoId;
    estadoApp.fimDaListaCarros = _fimDaLista;
  }

  // reiniciar = true: começa do zero (abertura da tela, pesquisa, atualização).
  // reiniciar = false: busca a próxima página (lazy-loading).
  void _carregarCarros({bool reiniciar = false}) {
    if (reiniciar) {
      _versaoBusca++;
      _carros = [];
      _ultimoId = 0;
      _fimDaLista = false;
      _carregandoCarros = false;
      _carregandoMais = false;
      estadoApp.carrosCarregados = [];
      estadoApp.posicaoRolagemCarros = 0;
    } else if (_carregandoCarros ||
        _carregandoMais ||
        _fimDaLista ||
        _falhou) {
      return;
    }

    final int versao = _versaoBusca;
    final bool primeiraPagina = _carros.isEmpty;

    setState(() {
      _falhou = false;
      if (primeiraPagina) {
        _carregandoCarros = true;
      } else {
        _carregandoMais = true;
      }
    });

    estadoApp
        .buscarCarros(busca: estadoApp.filtro, ultimoId: _ultimoId)
        .then((carros) {
          if (!mounted || versao != _versaoBusca) return;

          setState(() {
            _carros.addAll(carros);
            if (carros.isNotEmpty) {
              _ultimoId = carros.last['_id'] as int;
            }
            // Página incompleta = acabaram os carros no servidor.
            _fimDaLista = carros.length < TAMANHO_PAGINA_CARROS;
            _carregandoCarros = false;
            _carregandoMais = false;
          });

          _salvarNoEstado();

          // Se a página não preencheu a tela (não há rolagem), busca a próxima.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _verificarFimDaLista();
          });
        })
        .catchError((erro) {
          if (!mounted || versao != _versaoBusca) return;

          setState(() {
            _carregandoCarros = false;
            _carregandoMais = false;
            _falhou = true;
          });
          Toast.show(
            'Não foi possível conectar aos serviços. Verifique se o back-end está ativo.',
            duration: Toast.lengthLong,
            gravity: Toast.bottom,
          );
          debugPrint('Erro ao carregar carros: $erro');
        });
  }

  Future<void> _atualizarCarros() async {
    _esperaDigitacao?.cancel();
    _controladorFiltro.text = "";
    estadoApp.filtro = "";

    _carregarCarros(reiniciar: true);
  }

  // Enquanto o usuário digita, espera 400 ms de pausa antes de consultar o
  // servidor (evita uma requisição a cada letra).
  void _aplicarFiltro(String filtro) {
    estadoApp.filtro = filtro;
    // A lista salva não vale mais para o novo filtro.
    estadoApp.carrosCarregados = [];

    setState(() {}); // atualiza o botão de limpar

    _esperaDigitacao?.cancel();
    _esperaDigitacao = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _carregarCarros(reiniciar: true);
    });
  }

  // Pesquisa imediata (tecla "buscar" do teclado e botão de limpar).
  void _pesquisarAgora(String filtro) {
    _esperaDigitacao?.cancel();
    estadoApp.filtro = filtro;

    _carregarCarros(reiniciar: true);
  }

  Widget _exibirMensagemCarrosInexistentes() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Icon(
          _falhou ? Icons.cloud_off : Icons.search_off,
          size: 40,
          color: Colors.black45,
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            _falhou
                ? "não foi possível carregar os carros\npuxe para baixo para tentar de novo"
                : "nenhum carro encontrado",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }

  Widget _exibirCarros() {
    return Stack(
      children: [
        GridView.builder(
          controller: _controladorRolagem,
          scrollDirection: Axis.vertical,
          physics: const AlwaysScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 2,
            mainAxisExtent: 285,
          ),
          itemCount: _carros.length,
          itemBuilder: (context, index) {
            return CartaoCarro(carro: _carros[index]);
          },
        ),
        // Indicador do lazy-loading (carregando a próxima página).
        if (_carregandoMais)
          const Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Center(
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: Image.asset("recursos/imagens/avatar.png"),
        ),
        title: SizedBox(
          height: 42,
          child: TextField(
            controller: _controladorFiltro,
            onChanged: _aplicarFiltro,
            onSubmitted: _pesquisarAgora,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: "Buscar marca ou modelo...",
              hintStyle: const TextStyle(fontSize: 14),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              border: const OutlineInputBorder(),
              suffixIcon: _controladorFiltro.text.isEmpty
                  ? const Icon(Icons.search)
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controladorFiltro.clear();
                        _pesquisarAgora("");
                      },
                    ),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: estadoApp.usuario != null
                ? IconButton(
                    tooltip: "Sair",
                    onPressed: () {
                      Autenticador.logout().then((_) {
                        setState(() {
                          estadoApp.logout();
                        });

                        Toast.show(
                          "Você foi desconectado com sucesso",
                          duration: Toast.lengthLong,
                          gravity: Toast.bottom,
                        );
                      });
                    },
                    icon: const Icon(Icons.logout),
                  )
                : IconButton(
                    tooltip: "Entrar",
                    onPressed: () {
                      Autenticador.login().then((Usuario? usuario) {
                        setState(() {
                          estadoApp.login(usuario);
                        });

                        Toast.show(
                          "Você foi conectado com sucesso",
                          duration: Toast.lengthLong,
                          gravity: Toast.bottom,
                        );
                      });
                    },
                    icon: const Icon(Icons.login),
                  ),
          ),
        ],
      ),
      body: _carregandoCarros
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              color: Colors.red,
              onRefresh: () => _atualizarCarros(),
              child: _carros.isEmpty
                  ? _exibirMensagemCarrosInexistentes()
                  : _exibirCarros(),
            ),
    );
  }
}
