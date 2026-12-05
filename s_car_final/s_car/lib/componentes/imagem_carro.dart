import 'package:flutter/material.dart';
import 'package:s_car/api/servicos.dart';

// As imagens também são servidas pelo back-end (nginx na porta 5005).
class ImagemCarro extends StatelessWidget {
  final String arquivo;
  final BoxFit fit;
  const ImagemCarro({super.key, required this.arquivo, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    if (arquivo.isEmpty) return _imagemIndisponivel();
    return Image.network(
      formatarURLArquivo(arquivo),
      fit: fit,
      width: double.infinity,
      errorBuilder: (context, erro, pilha) => _imagemIndisponivel(),
    );
  }

  Widget _imagemIndisponivel() => Container(
    color: Colors.black12,
    alignment: Alignment.center,
    child: const Icon(Icons.directions_car, size: 48, color: Colors.black38),
  );
}
