import 'dart:io';
import 'package:flutter/material.dart';
import 'db.dart';
import 'pdf_estilo.dart';
import 'widgets.dart' show kVerde;

/// Pregunta al administrador si quiere agregar su firma a ESTE documento.
/// Devuelve false si cancela. Si el consorcio no tiene firma cargada, no pregunta
/// y el PDF sale sin sección de firma.
Future<bool> confirmarFirma(BuildContext context, dynamic consorcioId) async {
  pdfFirmaActiva = false;
  if (consorcioId == null) return true;
  final cons = await Db.one('consorcios', consorcioId as int);
  final ruta = (cons?['firma'] ?? '').toString();
  if (ruta.isEmpty || !File(ruta).existsSync()) return true;
  if (!context.mounted) return false;
  final r = await showDialog<int>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('¿Agregar tu firma?'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('La firma solo se agrega a este documento si la activás.', style: TextStyle(fontSize: 16)),
        const SizedBox(height: 12),
        Container(
          height: 80,
          width: double.infinity,
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black26), borderRadius: BorderRadius.circular(8)),
          child: Image.file(File(ruta), fit: BoxFit.contain),
        ),
      ]),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, 0), child: const Text('Cancelar')),
        OutlinedButton(onPressed: () => Navigator.pop(d, 1), child: const Text('SIN FIRMA')),
        FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kVerde),
            onPressed: () => Navigator.pop(d, 2),
            child: const Text('CON FIRMA')),
      ],
    ),
  );
  if (r == null || r == 0) return false;
  pdfFirmaActiva = r == 2;
  return true;
}
