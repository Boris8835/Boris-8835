import 'package:flutter/material.dart';
import '../db.dart';
import '../widgets.dart';

/// Juicios y movimientos bancarios que van en la liquidación (art. 10).
class DatosLiquidacionScreen extends StatelessWidget {
  final int consorcioId;
  final String consorcioNombre;
  final String periodo;
  const DatosLiquidacionScreen(
      {super.key, required this.consorcioId, required this.consorcioNombre, required this.periodo});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('$consorcioNombre · ${periodoTexto(periodo)}', style: const TextStyle(fontSize: 18)),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: kNaranja,
            tabs: [Tab(text: 'JUICIOS'), Tab(text: 'BANCO')],
          ),
        ),
        body: TabBarView(children: [
          _Juicios(consorcioId: consorcioId, nombre: consorcioNombre),
          _Banco(consorcioId: consorcioId, periodo: periodo),
        ]),
      ),
    );
  }
}

// ---------------- Juicios ----------------
class _Juicios extends StatefulWidget {
  final int consorcioId;
  final String nombre;
  const _Juicios({required this.consorcioId, required this.nombre});

  @override
  State<_Juicios> createState() => _JuiciosState();
}

class _JuiciosState extends State<_Juicios> {
  List<Map<String, dynamic>> _l = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final l = await Db.all('juicios', where: 'consorcio_id = ?', args: [widget.consorcioId]);
    if (mounted) setState(() => _l = l);
  }

  Future<void> _editar([Map<String, dynamic>? j]) async {
    final car = TextEditingController(text: j?['caratula']?.toString());
    final exp = TextEditingController(text: j?['expediente']?.toString());
    final juz = TextEditingController(text: j?['juzgado']?.toString());
    final est = TextEditingController(text: j?['estado']?.toString());
    final monto = TextEditingController(text: j?['monto']?.toString() ?? '');
    final notas = TextEditingController(text: j?['notas']?.toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(j == null ? 'Nuevo juicio' : 'Juicio'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: car, decoration: deco('Carátula (ej: Pérez c/ Consorcio s/ daños)')),
            const SizedBox(height: 8),
            TextField(controller: exp, decoration: deco('Expediente N°')),
            const SizedBox(height: 8),
            TextField(controller: juz, decoration: deco('Juzgado / fuero')),
            const SizedBox(height: 8),
            TextField(controller: est, decoration: deco('Estado (en trámite, sentencia...)')),
            const SizedBox(height: 8),
            TextField(
                controller: monto,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: deco('Monto reclamado (\$)')),
            const SizedBox(height: 8),
            TextField(controller: notas, decoration: deco('Notas'), maxLines: 2),
          ]),
        ),
        actions: [
          if (j != null)
            TextButton(
                onPressed: () async {
                  await Db.delete('juicios', j['id'] as int);
                  if (d.mounted) Navigator.pop(d, true);
                },
                child: const Text('Eliminar', style: TextStyle(color: kRojo))),
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () async {
                if (car.text.trim().isEmpty) {
                  aviso(d, 'Ingresá la carátula');
                  return;
                }
                await Db.save('juicios', {
                  'id': j?['id'],
                  'consorcio_id': widget.consorcioId,
                  'consorcio_nombre': widget.nombre,
                  'caratula': car.text.trim(),
                  'expediente': exp.text.trim(),
                  'juzgado': juz.text.trim(),
                  'estado': est.text.trim(),
                  'monto': parseNumero(monto.text) ?? 0.0,
                  'notas': notas.text.trim(),
                });
                if (d.mounted) Navigator.pop(d, true);
              },
              child: const Text('GUARDAR')),
        ],
      ),
    );
    if (ok == true) await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
          backgroundColor: kNaranja,
          foregroundColor: Colors.black,
          onPressed: () => _editar(),
          icon: const Icon(Icons.add),
          label: const Text('NUEVO JUICIO', style: TextStyle(fontWeight: FontWeight.w800))),
      body: _l.isEmpty
          ? const Center(
              child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Sin juicios cargados.\nSi el consorcio no es parte de ningún juicio, la liquidación dirá "Sin juicios".',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 17))))
          : ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
              for (final j in _l)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.gavel, size: 34, color: kAzul),
                    title: Text('${j['caratula']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('Expte. ${j['expediente'] ?? ''} · ${j['juzgado'] ?? ''}\n${j['estado'] ?? ''} · ${fmtPlata(j['monto'] as num?)}'),
                    isThreeLine: true,
                    onTap: () => _editar(j),
                  ),
                ),
            ]),
    );
  }
}

// ---------------- Banco ----------------
class _Banco extends StatefulWidget {
  final int consorcioId;
  final String periodo;
  const _Banco({required this.consorcioId, required this.periodo});

  @override
  State<_Banco> createState() => _BancoState();
}

class _BancoState extends State<_Banco> {
  List<Map<String, dynamic>> _l = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final todos =
        await Db.all('banco_mov', where: 'consorcio_id = ?', args: [widget.consorcioId], orderBy: 'fecha ASC, id ASC');
    final l = todos.where((m) => (m['fecha'] ?? '').toString().startsWith(widget.periodo)).toList();
    if (mounted) setState(() => _l = l);
  }

  Future<void> _editar([Map<String, dynamic>? m]) async {
    final base = DateTime.tryParse('${widget.periodo}-01') ?? DateTime.now();
    var fecha = DateTime.tryParse((m?['fecha'] ?? '').toString()) ??
        (DateTime.now().year == base.year && DateTime.now().month == base.month ? DateTime.now() : base);
    final con = TextEditingController(text: m?['concepto']?.toString());
    final deb = TextEditingController(text: (m?['debito'] ?? 0) == 0 ? '' : m!['debito'].toString());
    final cre = TextEditingController(text: (m?['credito'] ?? 0) == 0 ? '' : m!['credito'].toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setD) => AlertDialog(
          title: Text(m == null ? 'Movimiento bancario' : 'Editar movimiento'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                icon: const Icon(Icons.event),
                label: Text(fmtFecha(fecha.toIso8601String())),
                onPressed: () async {
                  final f = await elegirFecha(d, fecha);
                  if (f != null) setD(() => fecha = f);
                },
              ),
              const SizedBox(height: 8),
              TextField(controller: con, decoration: deco('Concepto (como figura en el extracto)')),
              const SizedBox(height: 8),
              TextField(
                  controller: cre,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: deco('Crédito / depósito (\$)')),
              const SizedBox(height: 8),
              TextField(
                  controller: deb,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: deco('Débito / extracción (\$)')),
            ]),
          ),
          actions: [
            if (m != null)
              TextButton(
                  onPressed: () async {
                    await Db.delete('banco_mov', m['id'] as int);
                    if (d.mounted) Navigator.pop(d, true);
                  },
                  child: const Text('Eliminar', style: TextStyle(color: kRojo))),
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
            FilledButton(
                onPressed: () async {
                  final c = parseNumero(cre.text) ?? 0.0, db = parseNumero(deb.text) ?? 0.0;
                  if (c == 0 && db == 0) {
                    aviso(d, 'Ingresá un crédito o un débito');
                    return;
                  }
                  await Db.save('banco_mov', {
                    'id': m?['id'],
                    'consorcio_id': widget.consorcioId,
                    'fecha': fecha.toIso8601String(),
                    'concepto': con.text.trim(),
                    'credito': c,
                    'debito': db,
                  });
                  if (d.mounted) Navigator.pop(d, true);
                },
                child: const Text('GUARDAR')),
          ],
        ),
      ),
    );
    if (ok == true) await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final cred = _l.fold<double>(0, (a, m) => a + ((m['credito'] as num?)?.toDouble() ?? 0));
    final deb = _l.fold<double>(0, (a, m) => a + ((m['debito'] as num?)?.toDouble() ?? 0));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
          backgroundColor: kNaranja,
          foregroundColor: Colors.black,
          onPressed: () => _editar(),
          icon: const Icon(Icons.add),
          label: const Text('MOVIMIENTO', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
                'Cargá los movimientos del extracto del mes para conciliar.\nCréditos: ${fmtPlata(cred)}   Débitos: ${fmtPlata(deb)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
        if (_l.isEmpty)
          const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Sin movimientos bancarios en este mes.', textAlign: TextAlign.center, style: TextStyle(fontSize: 17))),
        for (final m in _l)
          Card(
            child: ListTile(
              leading: Icon(((m['credito'] as num?) ?? 0) > 0 ? Icons.south_west : Icons.north_east,
                  color: ((m['credito'] as num?) ?? 0) > 0 ? kVerde : kRojo, size: 32),
              title: Text('${m['concepto'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(fmtFecha(m['fecha']?.toString())),
              trailing: Text(
                  ((m['credito'] as num?) ?? 0) > 0 ? fmtPlata(m['credito'] as num?) : '- ${fmtPlata(m['debito'] as num?)}',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: ((m['credito'] as num?) ?? 0) > 0 ? kVerde : kRojo)),
              onTap: () => _editar(m),
            ),
          ),
      ]),
    );
  }
}
