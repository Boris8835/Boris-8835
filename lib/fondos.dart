import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'db.dart';
import 'pdf_estilo.dart';
import 'rubros.dart';
import 'widgets.dart' show fmtFecha, fmtPlata, periodoTexto;

double _n(dynamic v) => (v as num?)?.toDouble() ?? 0;
double _r2(double v) => double.parse(v.toStringAsFixed(2));
const double kPorcFondoReservaInicial = 10;

class FilaFondo {
  final String concepto;
  final double entrada; // Entrada / Debe
  final double salida; // Salida / Haber
  final double saldo;
  final String tipo; // inicial, ordinarias, deudas, reserva, extra, ingreso
  FilaFondo(this.concepto, this.entrada, this.salida, this.saldo, this.tipo);
}

class MovimientoFondos {
  final String periodo;
  final List<FilaFondo> filas; // ingresos (y reserva)
  final Map<int, List<Map<String, dynamic>>> gastosPorRubro;
  final double saldoInicial, expensas, extra, reserva, deudas, otros, gastos;
  final double totalEntradas, totalSalidas, resultado;
  final bool editableSaldo, reservaApartada;
  final double porcReserva;
  MovimientoFondos({
    required this.periodo,
    required this.filas,
    required this.gastosPorRubro,
    required this.saldoInicial,
    required this.expensas,
    required this.extra,
    required this.reserva,
    required this.deudas,
    required this.otros,
    required this.gastos,
    required this.totalEntradas,
    required this.totalSalidas,
    required this.resultado,
    required this.editableSaldo,
    required this.reservaApartada,
    required this.porcReserva,
  });
}

String _per(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
String _perDe(dynamic iso) {
  final d = DateTime.tryParse((iso ?? '').toString());
  return d == null ? '' : _per(d.toLocal());
}

class Fondos {
  /// Movimiento de fondos del mes.
  /// - Saldo inicial: resultado del mes anterior; si no hubo movimiento anterior es editable.
  /// - Expensas ordinarias: parte ordinaria de lo cobrado en el mes de las expensas de ese mes.
  /// - Deudas y convenios: parte ordinaria de expensas atrasadas cobradas en el mes.
  /// - Fondo de reserva: % (editable) de las expensas ordinarias cobradas.
  /// - Gastos del mes agrupados por rubro. Resultado = entradas - salidas.
  static Future<MovimientoFondos> calcular(int consorcioId, String periodo) async {
    final gastos = await Db.all('gastos', where: 'consorcio_id = ?', args: [consorcioId], orderBy: 'fecha ASC');
    final ingresos = await Db.all('ingresos', where: 'consorcio_id = ?', args: [consorcioId], orderBy: 'fecha ASC');
    final pagos = await Db.all('pagos', where: 'consorcio_id = ?', args: [consorcioId], orderBy: 'fecha ASC');
    final exp = await Db.all('expensas', where: 'consorcio_id = ?', args: [consorcioId]);
    final porId = {for (final e in exp) e['id']: e};
    final cfg = await Db.cfgDe(consorcioId);
    final porc = double.tryParse(cfg['porc_reserva'] ?? '') ?? kPorcFondoReservaInicial;
    final apartada = (cfg['reserva_apartada'] ?? '1') == '1';

    final meses = <String>{
      for (final g in gastos) _perDe(g['fecha']),
      for (final i in ingresos) _perDe(i['fecha']),
      for (final p in pagos) _perDe(p['fecha']),
      for (final k in cfg.keys)
        if (k.startsWith('saldo_inicial:')) k.substring('saldo_inicial:'.length),
    }..remove('');
    var inicio = meses.isEmpty ? periodo : (meses.toList()..sort()).first;
    if (inicio.compareTo(periodo) > 0) inicio = periodo;

    bool esDeuda(Map<String, dynamic> p, String mes) {
      final e = p['expensa_id'] == null ? null : porId[p['expensa_id']];
      if (e == null) return true; // pago sin detalle: saldo anterior
      if ((e['tipo'] ?? 'Expensa') == 'Saldo anterior') return true;
      return (e['periodo'] ?? '').toString().compareTo(mes) < 0;
    }

    // parte ordinaria de un pago (el resto es extraordinaria)
    double ordDe(Map<String, dynamic> p) {
      final e = p['expensa_id'] == null ? null : porId[p['expensa_id']];
      final monto = _n(p['monto']);
      if (e == null || (e['tipo'] ?? 'Expensa') == 'Saldo anterior') return monto;
      final total = _n(e['total']);
      return total > 0 ? monto * _n(e['ordinarias']) / total : monto;
    }

    var arrastre = 0.0;
    var mes = inicio;
    late MovimientoFondos ultimo;
    while (true) {
      final primero = mes == inicio;
      if (primero) arrastre = double.tryParse(cfg['saldo_inicial:$mes'] ?? '') ?? 0.0;

      final pm = pagos.where((p) => _perDe(p['fecha']) == mes).toList();
      var cobOrd = 0.0, cobExt = 0.0, deuOrd = 0.0, deuExt = 0.0;
      for (final p in pm) {
        final o = ordDe(p);
        final x = _n(p['monto']) - o;
        if (esDeuda(p, mes)) {
          deuOrd += o;
          deuExt += x;
        } else {
          cobOrd += o;
          cobExt += x;
        }
      }
      cobOrd = _r2(cobOrd);
      deuOrd = _r2(deuOrd);
      final extra = _r2(cobExt + deuExt);
      final reserva = porc > 0 ? _r2(cobOrd * porc / 100) : 0.0;
      final otrosList = ingresos.where((i) => _perDe(i['fecha']) == mes).toList();
      final otros = _r2(otrosList.fold(0.0, (a, i) => a + _n(i['monto'])));
      final gl = gastos.where((g) => _perDe(g['fecha']) == mes).toList();
      final porRubro = <int, List<Map<String, dynamic>>>{};
      for (final g in gl) {
        final r = (g['rubro'] as int?) ?? 10;
        porRubro.putIfAbsent(r < 1 || r > 10 ? 10 : r, () => []).add(g);
      }
      final totGastos = _r2(gl.fold(0.0, (a, g) => a + _n(g['monto'])));

      final filas = <FilaFondo>[];
      var saldo = arrastre;
      filas.add(FilaFondo('Saldo inicial', saldo >= 0 ? saldo : 0, saldo < 0 ? -saldo : 0, saldo, 'inicial'));
      saldo += cobOrd;
      filas.add(FilaFondo('Expensas ordinarias', cobOrd, 0, _r2(saldo), 'ordinarias'));
      saldo += deuOrd;
      filas.add(FilaFondo('Deudas y convenios (ordinarias atrasadas)', deuOrd, 0, _r2(saldo), 'deudas'));
      if (porc > 0) {
        final txt = 'Fondo de reserva (${porc.toStringAsFixed(porc == porc.roundToDouble() ? 0 : 2)} %)';
        if (apartada) {
          saldo -= reserva;
          filas.add(FilaFondo(txt, 0, reserva, _r2(saldo), 'reserva'));
        } else {
          saldo += reserva;
          filas.add(FilaFondo(txt, reserva, 0, _r2(saldo), 'reserva'));
        }
      }
      if (extra > 0.005) {
        saldo += extra;
        filas.add(FilaFondo('Expensas extraordinarias cobradas', extra, 0, _r2(saldo), 'extra'));
      }
      for (final i in otrosList) {
        saldo += _n(i['monto']);
        filas.add(FilaFondo('${i['concepto'] ?? 'Ingreso'}', _n(i['monto']), 0, _r2(saldo), 'ingreso'));
      }
      final entradas = _r2((arrastre >= 0 ? arrastre : 0) + cobOrd + deuOrd + extra + otros + (apartada ? 0 : reserva));
      final salidas = _r2((arrastre < 0 ? -arrastre : 0) + totGastos + (apartada ? reserva : 0));
      final resultado = _r2(entradas - salidas);
      ultimo = MovimientoFondos(
        periodo: mes,
        filas: filas,
        gastosPorRubro: porRubro,
        saldoInicial: arrastre,
        expensas: cobOrd,
        extra: extra,
        reserva: reserva,
        deudas: deuOrd,
        otros: otros,
        gastos: totGastos,
        totalEntradas: entradas,
        totalSalidas: salidas,
        resultado: resultado,
        editableSaldo: primero,
        reservaApartada: apartada,
        porcReserva: porc,
      );
      if (mes == periodo) break;
      arrastre = resultado;
      final d = DateTime.parse('$mes-01');
      mes = _per(DateTime(d.year, d.month + 1));
    }
    return ultimo;
  }
}

Future<File> pdfMovimientoFondos(Map<String, dynamic>? cons, String consorcioNombre, MovimientoFondos m) async {
  final logo = await cargarLogo();
  final firma = await cargarFirma(cons);
  String pl(num v) => limpio(fmtPlata(v));
  final ok = m.resultado >= 0;
  final doc = pw.Document(title: 'Movimiento de fondos', author: 'Consorcio Field');
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    footer: pdfPie,
    build: (c) => [
      pdfEncabezado('Movimiento de fondos', '$consorcioNombre  -  ${periodoTexto(m.periodo)}', logo, etiqueta: 'FONDOS'),
      pw.SizedBox(height: 12),
      pw.Row(children: [
        pdfKpi('Total entradas', pl(m.totalEntradas), cVerde),
        pdfKpi('Total salidas', pl(m.totalSalidas), cRojo),
        pdfKpi('RESULTADO', pl(m.resultado), ok ? cAzul : cRojo),
      ]),
      pdfSeccion('Ingresos', color: cVerde),
      pdfTabla(
        ['Concepto', 'Entrada / Debe', 'Salida / Haber', 'Saldo'],
        [
          for (final f in m.filas)
            [
              pdfCelda(f.concepto, bold: f.tipo != 'ingreso'),
              pdfCelda(f.entrada > 0 ? pl(f.entrada) : '-', align: pw.TextAlign.right, color: cVerde),
              pdfCelda(f.salida > 0 ? pl(f.salida) : '-', align: pw.TextAlign.right, color: cRojo),
              pdfCelda(pl(f.saldo), align: pw.TextAlign.right, bold: true),
            ],
        ],
        [5, 2.6, 2.6, 2.6],
        color: cVerde,
        alin: [pw.TextAlign.left, pw.TextAlign.right, pw.TextAlign.right, pw.TextAlign.right],
      ),
      pdfSeccion('Gastos por rubro', color: cRojo),
      if (m.gastosPorRubro.isEmpty)
        pw.Text('Sin gastos en el período.', style: const pw.TextStyle(fontSize: 9.5, color: cTenue)),
      for (var r = 1; r <= 10; r++)
        if (m.gastosPorRubro[r] != null) ...[
          pw.Padding(
              padding: const pw.EdgeInsets.only(top: 6, bottom: 3),
              child: pw.Text('$r. ${kRubrosInfo[r - 1].nombre}',
                  style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: cAzul))),
          pdfTabla(
            ['Fecha', 'Proveedor / concepto', 'Comprobante', 'Monto'],
            [
              for (final g in m.gastosPorRubro[r]!)
                [
                  pdfCelda(fmtFecha(g['fecha']?.toString()), size: 9),
                  pdfCelda(
                      '${(g['proveedor'] ?? '').toString().trim().isEmpty ? '' : '${g['proveedor']}\n'}${g['concepto'] ?? ''}',
                      size: 9),
                  pdfCelda((g['comprobante'] ?? '').toString().isEmpty ? '-' : '${g['comprobante']}', size: 9),
                  pdfCelda(pl(_n(g['monto'])), align: pw.TextAlign.right, bold: true, size: 9),
                ]
            ],
            [2, 5, 3.4, 2.4],
            color: cRojo,
            alin: [pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.right],
          ),
          pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(top: 2),
                child: pw.Text(
                    'Total rubro $r: ${pl(m.gastosPorRubro[r]!.fold<double>(0, (a, g) => a + _n(g['monto'])))}',
                    style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: cRojo)),
              )),
        ],
      pdfSeccion('Resultado', color: cNavy),
      pdfTabla(
        ['Concepto', 'Importe'],
        [
          [pdfCelda('Total de entradas', bold: true), pdfCelda(pl(m.totalEntradas), align: pw.TextAlign.right, bold: true, color: cVerde)],
          [pdfCelda('Total de salidas (gastos${m.reservaApartada && m.reserva > 0 ? ' + fondo de reserva' : ''})', bold: true), pdfCelda('- ${pl(m.totalSalidas)}', align: pw.TextAlign.right, bold: true, color: cRojo)],
          [pdfCelda('RESULTADO (entradas - salidas)', bold: true), pdfCelda(pl(m.resultado), align: pw.TextAlign.right, bold: true, color: ok ? cVerde : cRojo)],
        ],
        [7, 3],
        color: cNavy,
        alin: [pw.TextAlign.left, pw.TextAlign.right],
      ),
      pw.SizedBox(height: 8),
      pw.Text('Documento generado el ${fmtFecha(DateTime.now().toIso8601String(), hora: true)}.',
          style: const pw.TextStyle(fontSize: 8.5, color: cTenue)),
      pdfBloqueFirma(cons, firma),
    ],
  ));
  return guardarPdf(doc, 'movimiento_fondos_${consorcioNombre}_${m.periodo}.pdf');
}
