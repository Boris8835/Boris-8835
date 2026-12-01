import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../db.dart';
import '../firma_pdf.dart';
import '../fondos.dart';
import '../rubros.dart';
import '../widgets.dart';
import 'gastos.dart';

/// Movimiento de fondos: ingresos, gastos por rubro y resultado (entradas - salidas).
class FondosScreen extends StatefulWidget {
  const FondosScreen({super.key});

  @override
  State<FondosScreen> createState() => _FondosScreenState();
}

class _FondosScreenState extends State<FondosScreen> {
  int? _cid;
  String _cnombre = '';
  DateTime _mes = DateTime(DateTime.now().year, DateTime.now().month);
  MovimientoFondos? _m;
  bool _cargando = false;

  String get _periodo => '${_mes.year}-${_mes.month.toString().padLeft(2, '0')}';

  Future<void> _cargar() async {
    if (_cid == null) return;
    setState(() => _cargando = true);
    final m = await Fondos.calcular(_cid!, _periodo);
    if (mounted) {
      setState(() {
        _m = m;
        _cargando = false;
      });
    }
  }

  void _cambiarMes(int d) {
    setState(() => _mes = DateTime(_mes.year, _mes.month + d));
    _cargar();
  }

  Future<void> _editarSaldo() async {
    final m = _m!;
    final c = TextEditingController(text: m.saldoInicial == 0 ? '' : m.saldoInicial.toStringAsFixed(2).replaceAll('.', ','));
    final r = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Saldo inicial'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('No hay movimientos anteriores. Cargá el saldo con el que arranca el consorcio.'),
          const SizedBox(height: 10),
          TextField(
            controller: c,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            style: const TextStyle(fontSize: 20),
            decoration: const InputDecoration(prefixText: r'$ ', border: OutlineInputBorder()),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('CANCELAR')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('GUARDAR')),
        ],
      ),
    );
    if (r == null) return;
    final v = double.tryParse(r.trim().replaceAll('.', '').replaceAll(',', '.'));
    await Db.setCfg(_cid!, 'saldo_inicial:${m.periodo}', v == null || v == 0 ? null : v.toString());
    _cargar();
  }

  Future<void> _editarReserva() async {
    final m = _m!;
    final c = TextEditingController(text: m.porcReserva.toStringAsFixed(m.porcReserva == m.porcReserva.roundToDouble() ? 0 : 2).replaceAll('.', ','));
    final r = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Fondo de reserva'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Porcentaje sobre las expensas ordinarias cobradas. Poné 0 si el consorcio no tiene fondo de reserva.'),
          const SizedBox(height: 10),
          TextField(
            controller: c,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))],
            style: const TextStyle(fontSize: 20),
            decoration: const InputDecoration(suffixText: '%', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 6),
          StatefulBuilder(
            builder: (ctx, set) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Apartarlo (Salida)'),
              subtitle: const Text('Apagado: se suma como Entrada.'),
              value: _apartar ??= m.reservaApartada,
              onChanged: (v) => set(() => _apartar = v),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('CANCELAR')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('GUARDAR')),
        ],
      ),
    );
    final apartar = _apartar ?? m.reservaApartada;
    _apartar = null;
    if (r == null) return;
    final v = double.tryParse(r.trim().replaceAll(',', '.'));
    if (v == null || v < 0 || v > 100) {
      if (mounted) aviso(context, 'Porcentaje no válido (0 a 100).');
      return;
    }
    await Db.setCfg(_cid!, 'porc_reserva', v.toString());
    await Db.setCfg(_cid!, 'reserva_apartada', apartar ? '1' : '0');
    _cargar();
  }

  bool? _apartar;

  Future<void> _agregarGasto(int rubro) async {
    // si el mes visible es el actual usa hoy; si no, el 1° del mes mostrado
    final hoy = DateTime.now();
    final f = (hoy.year == _mes.year && hoy.month == _mes.month) ? hoy : DateTime(_mes.year, _mes.month, 1);
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => GastoForm(consorcioId: _cid, consorcioNombre: _cnombre, rubro: rubro, fecha: f)));
    _cargar();
  }

  Future<void> _editarGasto(Map<String, dynamic> g) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => GastoForm(existente: g)));
    _cargar();
  }

  Future<void> _pdf() async {
    if (_m == null) return;
    if (!await confirmarFirma(context, _cid)) return;
    try {
      final cons = await Db.one('consorcios', _cid!);
      final f = await pdfMovimientoFondos(cons, _cnombre, _m!);
      await Share.shareXFiles([XFile(f.path, mimeType: 'application/pdf')],
          text: 'Movimiento de fondos - $_cnombre - ${periodoTexto(_periodo)}');
    } catch (e) {
      if (mounted) aviso(context, 'No se pudo generar el PDF: $e');
    }
  }

  Widget _celda(String t, {bool der = false, bool bold = false, Color? color, double size = 15}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
        child: Text(t,
            textAlign: der ? TextAlign.right : TextAlign.left,
            style: TextStyle(fontSize: size, fontWeight: bold ? FontWeight.w800 : FontWeight.w500, color: color)),
      );

  Widget _titulo(String t, Color c, {Widget? accion}) => Container(
        margin: const EdgeInsets.only(top: 14, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Expanded(child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))),
          if (accion != null) accion,
        ]),
      );

  Widget _ingresos(MovimientoFondos m) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kVerde)),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {0: FlexColumnWidth(3.4), 1: FlexColumnWidth(2.1), 2: FlexColumnWidth(2.1), 3: FlexColumnWidth(2.2)},
        border: const TableBorder(horizontalInside: BorderSide(color: Colors.black12)),
        children: [
          TableRow(decoration: const BoxDecoration(color: kVerde), children: [
            _celda('Concepto', bold: true, color: Colors.white, size: 13),
            _celda('Entrada\nDebe', der: true, bold: true, color: Colors.white, size: 13),
            _celda('Salida\nHaber', der: true, bold: true, color: Colors.white, size: 13),
            _celda('Saldo', der: true, bold: true, color: Colors.white, size: 13),
          ]),
          for (final f in m.filas)
            TableRow(children: [
              f.tipo == 'inicial' && m.editableSaldo
                  ? InkWell(
                      onTap: _editarSaldo,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                        child: Row(children: [
                          const Flexible(child: Text('Saldo inicial', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
                          const SizedBox(width: 4),
                          Icon(Icons.edit, size: 18, color: kAzul),
                        ]),
                      ))
                  : f.tipo == 'reserva'
                      ? InkWell(
                          onTap: _editarReserva,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                            child: Row(children: [
                              Flexible(child: Text(f.concepto, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
                              const SizedBox(width: 4),
                              Icon(Icons.edit, size: 18, color: kAzul),
                            ]),
                          ))
                      : _celda(f.concepto, bold: f.tipo != 'ingreso', size: 14),
              _celda(f.entrada > 0 ? fmtPlata(f.entrada) : '-', der: true, color: kVerde, size: 13),
              _celda(f.salida > 0 ? fmtPlata(f.salida) : '-', der: true, color: kRojo, size: 13),
              _celda(fmtPlata(f.saldo), der: true, bold: true, size: 13),
            ]),
        ],
      ),
    );
  }

  Widget _rubro(MovimientoFondos m, int r) {
    final info = kRubrosInfo[r - 1];
    final gs = m.gastosPorRubro[r] ?? [];
    final tot = gs.fold<double>(0, (a, g) => a + ((g['monto'] as num?)?.toDouble() ?? 0));
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: gs.isEmpty ? Colors.black26 : kRojo, width: 1.5)),
      child: ExpansionTile(
        key: PageStorageKey('rubro$r${m.periodo}'),
        initiallyExpanded: gs.isNotEmpty,
        leading: Icon(info.icono, color: kAzul),
        title: Text('${info.numero}. ${info.nombre}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        subtitle: Text(gs.isEmpty ? 'Sin gastos' : '${gs.length} gasto(s) · ${fmtPlata(tot)}',
            style: TextStyle(fontSize: 14, color: gs.isEmpty ? Colors.black54 : kRojo, fontWeight: FontWeight.w700)),
        children: [
          for (final g in gs)
            ListTile(
              dense: true,
              onTap: () => _editarGasto(g),
              title: Text(
                  '${(g['proveedor'] ?? '').toString().trim().isEmpty ? '' : '${g['proveedor']} - '}${g['concepto'] ?? ''}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              subtitle: Text(
                  '${fmtFecha(g['fecha']?.toString())}${(g['comprobante'] ?? '').toString().isEmpty ? '' : '  ·  ${g['comprobante']}'}',
                  style: const TextStyle(fontSize: 13)),
              trailing: Text(fmtPlata((g['monto'] as num?)?.toDouble() ?? 0),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: kRojo)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: kAzul),
                onPressed: () => _agregarGasto(r),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('AGREGAR GASTO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaTotal(String t, double v, Color c, {bool grande = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(t, style: TextStyle(fontSize: grande ? 18 : 16, fontWeight: FontWeight.w900))),
          Text(fmtPlata(v), style: TextStyle(fontSize: grande ? 24 : 18, fontWeight: FontWeight.w900, color: c)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final m = _m;
    return Scaffold(
      appBar: AppBar(title: const Text('Movimiento de fondos')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        ConsorcioDropdown(
          valor: _cid,
          onChanged: (c) {
            _cid = c?['id'] as int?;
            _cnombre = c?['nombre']?.toString() ?? '';
            _cargar();
          },
        ),
        const SizedBox(height: 8),
        Row(children: [
          IconButton(iconSize: 34, onPressed: () => _cambiarMes(-1), icon: const Icon(Icons.chevron_left)),
          Expanded(
              child: Text(periodoTexto(_periodo),
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900))),
          IconButton(iconSize: 34, onPressed: () => _cambiarMes(1), icon: const Icon(Icons.chevron_right)),
        ]),
        if (_cid == null)
          const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Elegí un consorcio para ver el movimiento de fondos.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 17)))
        else if (_cargando || m == null)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else ...[
          _titulo('INGRESOS', kVerde),
          _ingresos(m),
          const SizedBox(height: 4),
          Text(
              'Expensas ordinarias y deudas y convenios se suman solos con lo cobrado en el mes. Tocá el lápiz para cambiar el saldo inicial (si no hay mes anterior) o el % del fondo de reserva.',
              style: const TextStyle(fontSize: 13, color: Colors.black87)),
          _titulo('GASTOS POR RUBRO', kRojo),
          for (var r = 1; r <= 10; r++) _rubro(m, r),
          _titulo('RESULTADO', const Color(0xFF1B2A41)),
          Card(
            color: m.resultado >= 0 ? const Color(0xFFE8F5E9) : const Color(0xFFFDECEA),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: m.resultado >= 0 ? kVerde : kRojo, width: 2.5)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                _filaTotal('Total entradas', m.totalEntradas, kVerde),
                _filaTotal('- Total salidas', m.totalSalidas, kRojo),
                const Divider(thickness: 2),
                _filaTotal('RESULTADO FINAL', m.resultado, m.resultado >= 0 ? kVerde : kRojo, grande: true),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          BotonGrande(icono: Icons.picture_as_pdf, texto: 'COMPARTIR PDF', color: kVerde, onPressed: _pdf),
          const SizedBox(height: 30),
        ],
      ]),
    );
  }
}
