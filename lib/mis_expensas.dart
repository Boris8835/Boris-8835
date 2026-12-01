import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'db.dart';
import 'expensas.dart';
import 'firma_pdf.dart';
import 'fondos.dart';
import 'pdf_estilo.dart';
import 'screens/gastos.dart' show kRubros;
import 'widgets.dart' show aviso, fmtFecha, fmtPlata, periodoTexto;

// =====================================================================
// Liquidación de expensas con el modelo "Mis expensas" (art. 10 y
// disposición 1146/2024): cabecera, 10 rubros con total y %, estado
// financiero, banco, estado patrimonial, juicios, notas, estado de
// cuentas y prorrateo por unidad, formas de pago y QR.
// =====================================================================
double _n(dynamic v) => (v as num?)?.toDouble() ?? 0;
String _pl(num v) => limpio(fmtPlata(v));
String _s(dynamic v) => (v ?? '').toString().trim();
bool _extra(Map<String, dynamic> g) => g['tipo'] == 'Expensa extraordinaria';
int _rubroDe(Map<String, dynamic> g) {
  final r = g['rubro'] as int?;
  return (r == null || r < 1 || r > 10) ? 10 : r;
}

String _periodoAnterior(String periodo) {
  final d = DateTime.parse('$periodo-01');
  final a = DateTime(d.year, d.month - 1);
  return '${a.year}-${a.month.toString().padLeft(2, '0')}';
}

/// Parte de un gasto que todavía no se pagó (cuotas restantes o pago parcial).
double _pendienteGasto(Map<String, dynamic> g) {
  final monto = _n(g['monto']);
  final forma = _s(g['forma_pago']);
  if (forma == 'Pago parcial') {
    final r = monto - _n(g['pagado']);
    return r > 0 ? r : 0;
  }
  if (forma == 'Cuotas') {
    final total = (g['cuotas'] as int?) ?? 1;
    final nro = (g['cuota_nro'] as int?) ?? 1;
    if (total > 0 && nro < total) return monto * (total - nro) / total;
  }
  return 0;
}

class _Datos {
  late Map<String, dynamic> cons;
  late List<Map<String, dynamic>> gastos, unidades, expensas, pagos, banco, juicios;
  late MovimientoFondos mes, anterior;
}

Future<_Datos> _cargar(int cid, String periodo) async {
  final d = _Datos();
  d.cons = (await Db.one('consorcios', cid)) ?? {};
  d.gastos = await Expensas.gastosDelPeriodo(cid, periodo);
  d.unidades = await Db.all('unidades', where: 'consorcio_id = ?', args: [cid], orderBy: 'piso, numero');
  d.expensas = await Db.all('expensas', where: 'consorcio_id = ?', args: [cid]);
  d.pagos = await Db.all('pagos', where: 'consorcio_id = ?', args: [cid], orderBy: 'fecha ASC');
  d.banco = await Db.all('banco_mov', where: 'consorcio_id = ?', args: [cid], orderBy: 'fecha ASC, id ASC');
  d.juicios = await Db.all('juicios', where: 'consorcio_id = ?', args: [cid]);
  d.mes = await Fondos.calcular(cid, periodo);
  d.anterior = await Fondos.calcular(cid, _periodoAnterior(periodo));
  return d;
}

/// Controles previos al envío: lo que suele faltar o salir mal en la liquidación.
Future<List<String>> validarMisExpensas(int cid, String periodo) async {
  final d = await _cargar(cid, periodo);
  final w = <String>[];
  final c = d.cons;
  if (_s(c['admin_matricula']).isEmpty) w.add('Falta el número de inscripción (matrícula) del administrador.');
  if (_s(c['admin_cuit']).isEmpty) w.add('Falta el CUIT del administrador.');
  if (_s(c['cuit']).isEmpty) w.add('Falta el CUIT del consorcio.');
  if (_s(c['qr_enlace']).isEmpty) {
    w.add('Falta el enlace del QR con facturas y comprobantes del período (obligatorio). Subí los comprobantes y probá que abra.');
  }
  if (_s(c['web_reclamos']).isEmpty || _s(c['tel_reclamos']).isEmpty) {
    w.add('Faltan el sitio web y/o el teléfono oficiales para reclamos.');
  }
  final sinComp = d.gastos.where((g) => _s(g['comprobante']).isEmpty).length;
  if (sinComp > 0) w.add('$sinComp gasto(s) sin número de comprobante.');
  final sinRubro = d.gastos.where((g) => g['rubro'] == null).length;
  if (sinRubro > 0) w.add('$sinRubro gasto(s) sin rubro: van a "10. Otros".');
  final cuotasSinNro = d.gastos.where((g) => g['forma_pago'] == 'Cuotas' && g['cuota_nro'] == null).length;
  if (cuotasSinNro > 0) w.add('$cuotasSinNro gasto(s) en cuotas sin indicar qué cuota se paga (ej: 3 de 10).');
  final sinPoliza = d.gastos.where((g) => _rubroDe(g) == 9 && _s(g['poliza']).isEmpty).length;
  if (sinPoliza > 0) w.add('$sinPoliza seguro(s) sin número de póliza.');
  if (d.banco.where((m) => _s(m['fecha']).startsWith(periodo)).isEmpty) {
    w.add('No hay movimientos bancarios cargados del mes (conciliación del extracto).');
  }
  final suma = d.unidades.fold<double>(0, (a, u) => a + _n(u['coeficiente']));
  if (d.unidades.isEmpty) {
    w.add('El consorcio no tiene unidades cargadas.');
  } else if ((suma - 100).abs() > 0.05) {
    w.add('Los porcentuales de las unidades suman ${suma.toStringAsFixed(2)} % y deberían sumar 100 %.');
  }
  if (!d.expensas.any((e) => e['periodo'] == periodo && (e['tipo'] ?? 'Expensa') == 'Expensa')) {
    w.add('Todavía no se emitieron las expensas del mes: el prorrateo es una vista previa.');
  }
  return w;
}

pw.Widget _totalRubro(String texto, PdfColor color) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 3, bottom: 4),
      child: pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(texto, style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: color))),
    );

pw.Widget _dato(String t) => pw.Text(limpio(t), style: const pw.TextStyle(fontSize: 9.5, color: cTexto));

Future<File> generarMisExpensas(int cid, String periodo) async {
  final d = await _cargar(cid, periodo);
  final c = d.cons;
  final logo = await cargarLogo();
  final firma = await cargarFirma(c);
  final nombre = _s(c['nombre']);
  final totalGastos = d.gastos.fold<double>(0, (a, g) => a + _n(g['monto']));
  final totOrd = d.gastos.where((g) => !_extra(g)).fold<double>(0, (a, g) => a + _n(g['monto']));
  final totExt = totalGastos - totOrd;

  final body = <pw.Widget>[
    pdfEncabezado('Mis expensas', '$nombre  -  ${periodoTexto(periodo)}', logo, etiqueta: 'LIQUIDACIÓN'),
    pw.SizedBox(height: 10),
    pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pdfInfoCard(
          'Administración',
          [
            ['Administrador/a', _s(c['admin_nombre']).isEmpty ? '-' : _s(c['admin_nombre'])],
            ['N° de inscripción', _s(c['admin_matricula']).isEmpty ? '-' : _s(c['admin_matricula'])],
            ['CUIT', _s(c['admin_cuit']).isEmpty ? '-' : _s(c['admin_cuit'])],
            ['Teléfono', _s(c['admin_tel']).isEmpty ? '-' : _s(c['admin_tel'])],
            ['Correo', _s(c['admin_email']).isEmpty ? '-' : _s(c['admin_email'])],
          ],
          cAzul),
      pdfInfoCard(
          'Consorcio',
          [
            ['Nombre', nombre],
            ['CUIT', _s(c['cuit']).isEmpty ? '-' : _s(c['cuit'])],
            ['Dirección', _s(c['direccion']).isEmpty ? '-' : _s(c['direccion'])],
            ['Período', periodoTexto(periodo)],
            ['Unidades', '${d.unidades.length}'],
          ],
          cNaranja),
    ]),
    pw.SizedBox(height: 10),
    pw.Row(children: [
      pdfKpi('Expensas ordinarias', _pl(totOrd), cAzul),
      pdfKpi('Expensas extraordinarias', _pl(totExt), cNaranja),
      pdfKpi('TOTAL DE GASTOS', _pl(totalGastos), cNavy),
    ]),
  ];

  // ---- Gastos por rubro (1 a 10)
  body.add(pdfSeccion('1 a 10 - Gastos por rubro', color: cNavy));
  for (var r = 1; r <= 10; r++) {
    final gs = d.gastos.where((g) => _rubroDe(g) == r).toList();
    final tot = gs.fold<double>(0, (a, g) => a + _n(g['monto']));
    final pct = totalGastos > 0 ? tot / totalGastos * 100 : 0.0;
    body.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8, bottom: 3),
        child: pw.Text('$r. ${kRubros[r - 1]}',
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: cAzul))));
    if (gs.isEmpty) {
      body.add(pw.Text('Sin gastos en el período.', style: const pw.TextStyle(fontSize: 9, color: cTenue)));
    } else if (r == 1) {
      body.add(pdfTabla(
        ['Empleado', 'Sueldo', 'Cargas sociales', 'Total'],
        [
          for (final g in gs)
            [
              pdfCelda(_s(g['concepto']), bold: true, size: 9),
              pdfCelda(_pl(_n(g['monto']) - _n(g['cargas'])), align: pw.TextAlign.right, size: 9),
              pdfCelda(_pl(_n(g['cargas'])), align: pw.TextAlign.right, size: 9),
              pdfCelda(_pl(_n(g['monto'])), align: pw.TextAlign.right, bold: true, size: 9),
            ]
        ],
        [5, 2.4, 2.6, 2.4],
        alin: [pw.TextAlign.left, pw.TextAlign.right, pw.TextAlign.right, pw.TextAlign.right],
      ));
    } else if (r == 9) {
      body.add(pdfTabla(
        ['Seguro / compañía', 'Póliza', 'Comprobante', 'Importe'],
        [
          for (final g in gs)
            [
              pdfCelda('${_s(g['concepto'])}\n${_s(g['proveedor'])}${_s(g['cuit']).isEmpty ? '' : ' (CUIT ${_s(g['cuit'])})'}', size: 9),
              pdfCelda(_s(g['poliza']).isEmpty ? '-' : _s(g['poliza']), size: 9),
              pdfCelda(_s(g['comprobante']).isEmpty ? '-' : _s(g['comprobante']), size: 9),
              pdfCelda(_pl(_n(g['monto'])), align: pw.TextAlign.right, bold: true, size: 9),
            ]
        ],
        [4.4, 2.2, 2.8, 2],
        alin: [pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.right],
      ));
    } else {
      body.add(pdfTabla(
        ['Concepto / proveedor', 'Comprobante', 'Cuota', 'Ordinarias', 'Extraord.'],
        [
          for (final g in gs)
            [
              pdfCelda(
                  '${_s(g['concepto'])}${_s(g['proveedor']).isEmpty ? '' : '\n${_s(g['proveedor'])}'}${_s(g['cuit']).isEmpty ? '' : ' (CUIT ${_s(g['cuit'])})'}',
                  size: 9),
              pdfCelda(_s(g['comprobante']).isEmpty ? '-' : _s(g['comprobante']), size: 9),
              pdfCelda(g['forma_pago'] == 'Cuotas' ? '${g['cuota_nro'] ?? 1} de ${g['cuotas'] ?? 1}' : '-', size: 9),
              pdfCelda(_extra(g) ? '-' : _pl(_n(g['monto'])), align: pw.TextAlign.right, size: 9),
              pdfCelda(_extra(g) ? _pl(_n(g['monto'])) : '-', align: pw.TextAlign.right, size: 9),
            ]
        ],
        [4.4, 2.8, 1.2, 2.2, 2.2],
        alin: [pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.right, pw.TextAlign.right],
      ));
    }
    body.add(_totalRubro('Total rubro $r: ${_pl(tot)}  -  ${pct.toStringAsFixed(2)} % del total de gastos', cNavy));
  }
  body.add(_totalRubro('TOTAL DE GASTOS: ${_pl(totalGastos)}  -  100,00 %', cRojo));

  // Honorarios del administrador
  final honor = d.gastos.where((g) => _rubroDe(g) == 8 && _s(g['concepto']).toLowerCase().contains('honorario')).toList();
  body.add(pdfSeccion('Honorarios del administrador', color: cNaranja));
  if (honor.isEmpty) {
    body.add(pw.Text('No se cargó el recibo de honorarios del período (rubro 8, concepto "Honorarios").',
        style: const pw.TextStyle(fontSize: 9, color: cTenue)));
  } else {
    for (final g in honor) {
      body.add(_dato('Recibo ${_s(g['comprobante']).isEmpty ? 's/n' : _s(g['comprobante'])} - ${_pl(_n(g['monto']))} - ${fmtFecha(g['fecha']?.toString())}'));
    }
  }

  // ---- Estado financiero
  final ant = d.anterior;
  final ingAnt = ant.expensas + ant.extra + ant.deudas + ant.otros;
  final ingMes = d.mes.expensas + d.mes.extra + d.mes.deudas + d.mes.otros;
  body.add(pdfSeccion('Estado financiero', color: cVerde));
  body.add(pdfTabla(
    ['Concepto', periodoTexto(_periodoAnterior(periodo)), periodoTexto(periodo)],
    [
      [pdfCelda('Saldo inicial'), pdfCelda(_pl(ant.saldoInicial), align: pw.TextAlign.right), pdfCelda(_pl(d.mes.saldoInicial), align: pw.TextAlign.right)],
      [pdfCelda('Ingresos - expensas cobradas'), pdfCelda(_pl(ant.expensas), align: pw.TextAlign.right), pdfCelda(_pl(d.mes.expensas), align: pw.TextAlign.right)],
      [pdfCelda('Ingresos - expensas extraordinarias'), pdfCelda(_pl(ant.extra), align: pw.TextAlign.right), pdfCelda(_pl(d.mes.extra), align: pw.TextAlign.right)],
      [pdfCelda('Ingresos - deudas y convenios'), pdfCelda(_pl(ant.deudas), align: pw.TextAlign.right), pdfCelda(_pl(d.mes.deudas), align: pw.TextAlign.right)],
      [pdfCelda('Ingresos - otros'), pdfCelda(_pl(ant.otros), align: pw.TextAlign.right), pdfCelda(_pl(d.mes.otros), align: pw.TextAlign.right)],
      [pdfCelda('TOTAL INGRESOS', bold: true), pdfCelda(_pl(ingAnt), align: pw.TextAlign.right, bold: true, color: cVerde), pdfCelda(_pl(ingMes), align: pw.TextAlign.right, bold: true, color: cVerde)],
      [pdfCelda('Fondo de reserva apartado'), pdfCelda(_pl(ant.reserva), align: pw.TextAlign.right), pdfCelda(_pl(d.mes.reserva), align: pw.TextAlign.right)],
      [pdfCelda('TOTAL EGRESOS (gastos)', bold: true), pdfCelda(_pl(ant.gastos), align: pw.TextAlign.right, bold: true, color: cRojo), pdfCelda(_pl(d.mes.gastos), align: pw.TextAlign.right, bold: true, color: cRojo)],
      [pdfCelda('SALDO AL CIERRE', bold: true), pdfCelda(_pl(ant.resultado), align: pw.TextAlign.right, bold: true), pdfCelda(_pl(d.mes.resultado), align: pw.TextAlign.right, bold: true)],
    ],
    [5, 3, 3],
    color: cVerde,
    alin: [pw.TextAlign.left, pw.TextAlign.right, pw.TextAlign.right],
  ));

  // ---- Resumen de movimientos bancarios
  final inicioMes = DateTime.parse('$periodo-01');
  var saldoBanco = 0.0;
  final movs = <Map<String, dynamic>>[];
  for (final m in d.banco) {
    final f = DateTime.tryParse(_s(m['fecha']));
    if (f == null) continue;
    if (f.isBefore(inicioMes)) {
      saldoBanco += _n(m['credito']) - _n(m['debito']);
    } else if (_s(m['fecha']).startsWith(periodo)) {
      movs.add(m);
    }
  }
  body.add(pdfSeccion('Resumen de movimientos bancarios', color: cAzul));
  final cuentaBanco = [_s(c['banco']), if (_s(c['cbu']).isNotEmpty) 'CVU/CBU: ${_s(c['cbu'])}', if (_s(c['alias']).isNotEmpty) 'Alias: ${_s(c['alias'])}'].where((x) => x.isNotEmpty).join(' - ');
  if (cuentaBanco.isNotEmpty) {
    body.add(_dato('Cuenta: $cuentaBanco'));
    body.add(pw.SizedBox(height: 3));
  }
  if (movs.isEmpty) {
    body.add(pw.Text('Sin movimientos bancarios cargados en el período.', style: const pw.TextStyle(fontSize: 9, color: cTenue)));
  } else {
    var corrido = saldoBanco;
    var tc = 0.0, td = 0.0;
    final filas = <List<pw.Widget>>[
      [pdfCelda('-', size: 9), pdfCelda('Saldo anterior', bold: true, size: 9), pdfCelda('', size: 9), pdfCelda('', size: 9), pdfCelda(_pl(corrido), align: pw.TextAlign.right, bold: true, size: 9)],
    ];
    for (final m in movs) {
      corrido += _n(m['credito']) - _n(m['debito']);
      tc += _n(m['credito']);
      td += _n(m['debito']);
      filas.add([
        pdfCelda(fmtFecha(m['fecha']?.toString()), size: 9),
        pdfCelda(_s(m['concepto']), size: 9),
        pdfCelda(_n(m['credito']) > 0 ? _pl(_n(m['credito'])) : '-', align: pw.TextAlign.right, color: cVerde, size: 9),
        pdfCelda(_n(m['debito']) > 0 ? _pl(_n(m['debito'])) : '-', align: pw.TextAlign.right, color: cRojo, size: 9),
        pdfCelda(_pl(corrido), align: pw.TextAlign.right, bold: true, size: 9),
      ]);
    }
    filas.add([
      pdfCelda('', size: 9),
      pdfCelda('TOTALES', bold: true, size: 9),
      pdfCelda(_pl(tc), align: pw.TextAlign.right, bold: true, color: cVerde, size: 9),
      pdfCelda(_pl(td), align: pw.TextAlign.right, bold: true, color: cRojo, size: 9),
      pdfCelda(_pl(corrido), align: pw.TextAlign.right, bold: true, size: 9),
    ]);
    body.add(pdfTabla(['Fecha', 'Concepto', 'Crédito', 'Débito', 'Saldo'], filas, [2, 4.4, 2.4, 2.4, 2.6],
        alin: [pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.right, pw.TextAlign.right, pw.TextAlign.right]));
  }

  // ---- Estado patrimonial
  final aCobrar = d.expensas.fold<double>(0, (a, e) => a + restaDe(e));
  final deudaProv = (await Db.all('gastos', where: 'consorcio_id = ?', args: [cid]))
      .where((g) => _s(g['fecha']).compareTo('$periodo-32') <= 0)
      .fold<double>(0, (a, g) => a + _pendienteGasto(g));
  final activo = d.mes.resultado + d.mes.reserva + aCobrar;
  body.add(pdfSeccion('Estado patrimonial', color: cNavy));
  body.add(pdfTabla(
    ['Concepto', 'Importe'],
    [
      [pdfCelda('ACTIVO', bold: true, color: cVerde), pdfCelda('')],
      [pdfCelda('Fondos disponibles (resultado del mes)'), pdfCelda(_pl(d.mes.resultado), align: pw.TextAlign.right)],
      [pdfCelda('Fondo de reserva apartado en el mes'), pdfCelda(_pl(d.mes.reserva), align: pw.TextAlign.right)],
      [pdfCelda('Expensas a cobrar (deuda de propietarios)'), pdfCelda(_pl(aCobrar), align: pw.TextAlign.right)],
      [pdfCelda('TOTAL ACTIVO', bold: true), pdfCelda(_pl(activo), align: pw.TextAlign.right, bold: true, color: cVerde)],
      [pdfCelda('PASIVO', bold: true, color: cRojo), pdfCelda('')],
      [pdfCelda('Deudas con proveedores (cuotas y pagos parciales pendientes)'), pdfCelda(_pl(deudaProv), align: pw.TextAlign.right)],
      [pdfCelda('TOTAL PASIVO', bold: true), pdfCelda(_pl(deudaProv), align: pw.TextAlign.right, bold: true, color: cRojo)],
      [pdfCelda('PATRIMONIO NETO (activo - pasivo)', bold: true), pdfCelda(_pl(activo - deudaProv), align: pw.TextAlign.right, bold: true)],
    ],
    [7, 3],
    color: cNavy,
    alin: [pw.TextAlign.left, pw.TextAlign.right],
  ));

  // ---- Juicios
  body.add(pdfSeccion('Juicios en los que el consorcio es parte', color: cRojo));
  if (d.juicios.isEmpty) {
    body.add(pw.Text('Sin juicios.', style: const pw.TextStyle(fontSize: 9.5, color: cTexto)));
  } else {
    body.add(pdfTabla(
      ['Carátula', 'Expediente / juzgado', 'Estado', 'Monto'],
      [
        for (final j in d.juicios)
          [
            pdfCelda(_s(j['caratula']), bold: true, size: 9),
            pdfCelda('${_s(j['expediente'])}\n${_s(j['juzgado'])}', size: 9),
            pdfCelda(_s(j['estado']), size: 9),
            pdfCelda(_pl(_n(j['monto'])), align: pw.TextAlign.right, size: 9),
          ]
      ],
      [4, 3.4, 2.2, 2.4],
      color: cRojo,
      alin: [pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.right],
    ));
  }

  // ---- Estado de cuentas y prorrateo por unidad
  body.add(pdfSeccion('Estado de cuentas y prorrateo por unidad', color: cNavy));
  final filasU = <List<pw.Widget>>[];
  var tAnt = 0.0, tPag = 0.0, tOrd = 0.0, tExt = 0.0, tDebe = 0.0;
  for (final u in d.unidades) {
    final coef = _n(u['coeficiente']);
    final mias = d.expensas.where((e) => e['unidad_id'] == u['id']).toList();
    final delMes = mias.where((e) => e['periodo'] == periodo && (e['tipo'] ?? 'Expensa') == 'Expensa').toList();
    final ord = delMes.isNotEmpty ? delMes.fold<double>(0, (a, e) => a + _n(e['ordinarias'])) : totOrd * coef / 100;
    final ext = delMes.isNotEmpty ? delMes.fold<double>(0, (a, e) => a + _n(e['extraordinarias'])) : totExt * coef / 100;
    final anteriores = mias.where((e) => (e['tipo'] ?? 'Expensa') == 'Saldo anterior' || _s(e['periodo']).compareTo(periodo) < 0).toList();
    final idsAnt = anteriores.map((e) => e['id']).toSet();
    final totAnt = anteriores.fold<double>(0, (a, e) => a + _n(e['total']));
    final misPagos = d.pagos.where((p) => p['unidad_id'] == u['id']).toList();
    final pagosAntes = misPagos
        .where((p) {
          final f = DateTime.tryParse(_s(p['fecha']));
          return f != null && f.isBefore(inicioMes) && (p['expensa_id'] == null || idsAnt.contains(p['expensa_id']));
        })
        .fold<double>(0, (a, p) => a + _n(p['monto']));
    final saldoAnt = totAnt - pagosAntes;
    final pagosMes = misPagos.where((p) => _s(p['fecha']).startsWith(periodo)).fold<double>(0, (a, p) => a + _n(p['monto']));
    final debe = saldoAnt + ord + ext - pagosMes;
    tAnt += saldoAnt;
    tPag += pagosMes;
    tOrd += ord;
    tExt += ext;
    tDebe += debe;
    filasU.add([
      pdfCelda('${_s(u['piso'])} ${_s(u['numero'])}', bold: true, size: 8.5),
      pdfCelda(_s(u['propietario']).isEmpty ? '-' : _s(u['propietario']), size: 8.5),
      pdfCelda('${coef.toStringAsFixed(2)}%', align: pw.TextAlign.right, size: 8.5),
      pdfCelda(_pl(saldoAnt), align: pw.TextAlign.right, size: 8.5),
      pdfCelda(_pl(pagosMes), align: pw.TextAlign.right, color: cVerde, size: 8.5),
      pdfCelda(_pl(ord), align: pw.TextAlign.right, size: 8.5),
      pdfCelda(_pl(ext), align: pw.TextAlign.right, size: 8.5),
      pdfCelda(_pl(debe), align: pw.TextAlign.right, bold: true, color: debe > 0.005 ? cRojo : cVerde, size: 8.5),
    ]);
  }
  filasU.add([
    pdfCelda('', size: 8.5),
    pdfCelda('TOTALES', bold: true, size: 8.5),
    pdfCelda('', size: 8.5),
    pdfCelda(_pl(tAnt), align: pw.TextAlign.right, bold: true, size: 8.5),
    pdfCelda(_pl(tPag), align: pw.TextAlign.right, bold: true, color: cVerde, size: 8.5),
    pdfCelda(_pl(tOrd), align: pw.TextAlign.right, bold: true, size: 8.5),
    pdfCelda(_pl(tExt), align: pw.TextAlign.right, bold: true, size: 8.5),
    pdfCelda(_pl(tDebe), align: pw.TextAlign.right, bold: true, color: cRojo, size: 8.5),
  ]);
  body.add(pdfTabla(
    ['Unidad', 'Propietario', '%', 'Saldo ant.', 'Pagos', 'Ordinarias', 'Extraord.', 'Debe'],
    filasU,
    [1.6, 3.2, 1.3, 2.2, 2.1, 2.2, 2.1, 2.3],
    color: cNavy,
    alin: [
      pw.TextAlign.left, pw.TextAlign.left, pw.TextAlign.right, pw.TextAlign.right,
      pw.TextAlign.right, pw.TextAlign.right, pw.TextAlign.right, pw.TextAlign.right
    ],
  ));
  body.add(pw.SizedBox(height: 3));
  body.add(pw.Text(
      'Cada unidad paga su porcentual (fijado por el reglamento) sobre el total a repartir. Debe = saldo anterior + ordinarias + extraordinarias - pagos del mes.',
      style: const pw.TextStyle(fontSize: 8.5, color: cTenue)));

  // ---- Reclamos y documentación (solo lo que está cargado)
  final enlace = _s(c['qr_enlace']);
  final web = _s(c['web_reclamos']);
  final telRec = _s(c['tel_reclamos']);
  final cuenta = [_s(c['banco']), if (_s(c['cbu']).isNotEmpty) 'CVU/CBU: ${_s(c['cbu'])}', if (_s(c['alias']).isNotEmpty) 'Alias: ${_s(c['alias'])}'].where((x) => x.isNotEmpty).join(' - ');
  if (enlace.isNotEmpty || web.isNotEmpty || telRec.isNotEmpty || cuenta.isNotEmpty) {
    body.add(pdfSeccion('Reclamos y documentación', color: cVerde));
    body.add(pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Expanded(
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          if (cuenta.isNotEmpty) ...[_dato('Cuenta del consorcio: $cuenta'), pw.SizedBox(height: 3)],
          if (web.isNotEmpty) _dato('Reclamos - sitio web: $web'),
          if (telRec.isNotEmpty) _dato('Reclamos - teléfono: $telRec'),
          if (enlace.isNotEmpty) ...[
            pw.SizedBox(height: 6),
            pw.Text('Documentación del período: facturas, comprobantes y constancia de aportes y contribuciones del personal.',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: cNavy)),
            pw.UrlLink(
                destination: enlace,
                child: pw.Text(limpio(enlace),
                    style: const pw.TextStyle(fontSize: 8.5, color: cAzul, decoration: pw.TextDecoration.underline))),
          ],
        ]),
      ),
      if (enlace.isNotEmpty)
        pw.Container(
          margin: const pw.EdgeInsets.only(left: 10),
          child: pw.Column(children: [
            pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: enlace, width: 84, height: 84),
            pw.SizedBox(height: 2),
            pw.Text('Escaneá para ver los comprobantes', style: const pw.TextStyle(fontSize: 7.5, color: cTenue)),
          ]),
        ),
    ]));
  }
  body.add(pw.SizedBox(height: 8));
  body.add(pw.Text('Documento generado el ${fmtFecha(DateTime.now().toIso8601String(), hora: true)}.',
      style: const pw.TextStyle(fontSize: 8.5, color: cTenue)));
  body.add(pdfBloqueFirma(c, firma));

  final doc = pw.Document(title: 'Mis expensas ${periodoTexto(periodo)}', author: 'Consorcio Field');
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    footer: pdfPie,
    build: (ctx) => body,
  ));
  return guardarPdf(doc, 'mis_expensas_${nombre}_$periodo.pdf');
}

/// Controla lo que suele faltar y, si el usuario confirma, comparte el PDF.
Future<void> compartirMisExpensas(BuildContext context, int cid, String periodo, String nombre) async {
  try {
    final avisos = await validarMisExpensas(cid, periodo);
    if (!context.mounted) return;
    if (avisos.isNotEmpty) {
      final seguir = await showDialog<bool>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('Antes de enviar, revisá'),
          content: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final a in avisos)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFB45309)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(a, style: const TextStyle(fontSize: 15))),
                  ]),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Corregir')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Generar igual')),
          ],
        ),
      );
      if (seguir != true) return;
    }
    if (!context.mounted) return;
    if (!await confirmarFirma(context, cid)) return;
    final f = await generarMisExpensas(cid, periodo);
    await Share.shareXFiles([XFile(f.path, mimeType: 'application/pdf')],
        text: 'Mis expensas - $nombre - ${periodoTexto(periodo)}');
  } catch (e) {
    if (context.mounted) aviso(context, 'No se pudo generar la liquidación: $e');
  }
}
