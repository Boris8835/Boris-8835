import 'package:flutter/material.dart';
import 'compartir_app.dart';
import 'db.dart';
import 'screens/consorcios.dart';
import 'screens/consulta.dart';
import 'screens/fondos.dart';
import 'screens/gastos.dart';
import 'screens/informe_financiero.dart';
import 'screens/ingresos.dart';
import 'screens/inspecciones.dart';
import 'screens/liquidacion.dart';
import 'screens/ordenes.dart';
import 'screens/plantillas.dart';
import 'screens/propietarios.dart';
import 'screens/reclamos.dart';
import 'widgets.dart';

const _kLogo = 'assets/icon/icon.png';

// =====================================================================
// Pantalla inicial: elegir el consorcio con el que se quiere trabajar
// =====================================================================
class Inicio extends StatefulWidget {
  const Inicio({super.key});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  List<Map<String, dynamic>> _lista = [];
  bool _listo = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final cs = await Db.all('consorcios', orderBy: 'nombre COLLATE NOCASE');
    final out = <Map<String, dynamic>>[];
    for (final c in cs) {
      final u = await Db.all('unidades', where: 'consorcio_id = ?', args: [c['id']]);
      out.add({...c, '_unidades': u.length});
    }
    if (!mounted) return;
    setState(() {
      _lista = out;
      _listo = true;
    });
  }

  Future<void> _abrir(Map<String, dynamic> c) async {
    consorcioActivo.value = c['id'] as int;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ConsorcioMenu(id: c['id'] as int)));
    consorcioActivo.value = null;
    await _cargar();
  }

  Future<void> _nuevo() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const ConsorcioForm()));
    await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(_kLogo, width: 48, height: 48, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          const Flexible(child: Text('Consorcio Field', overflow: TextOverflow.ellipsis)),
        ]),
        actions: [
          IconButton(
              tooltip: 'Compartir la app (solo desarrollador)',
              icon: const Icon(Icons.share),
              onPressed: () => compartirApp(context)),
          IconButton(
              tooltip: 'Acerca de',
              icon: const Icon(Icons.info_outline),
              onPressed: () => mostrarAcercaDe(context)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevo,
        backgroundColor: kNaranja,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add, size: 30),
        label: const Text('NUEVO CONSORCIO', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
      ),
      bottomNavigationBar: Container(
        color: kAzul,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: const SafeArea(
          top: false,
          child: Text(
            'Desarrollado por Boris Javier Casanueva Muñoz  ·  Tel. 385 5981413',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      body: !_listo
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Image.asset(_kLogo, width: 190, height: 190, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Elegí el consorcio con el que querés trabajar',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 14),
                if (_lista.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Todavía no cargaste consorcios.\nTocá NUEVO CONSORCIO para empezar.',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
                  ),
                for (final c in _lista) _TarjetaConsorcio(c: c, onTap: () => _abrir(c)),
              ],
            ),
    );
  }
}

class _TarjetaConsorcio extends StatelessWidget {
  final Map<String, dynamic> c;
  final VoidCallback onTap;
  const _TarjetaConsorcio({required this.c, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final n = c['_unidades'] as int;
    final dir = (c['direccion'] ?? '').toString().trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        borderRadius: BorderRadius.circular(22),
        elevation: 4,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [Color(0xFF0B2545), Color(0xFF1B4F9C)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight),
            ),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(width: 7, color: kNaranja),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
                    child: Row(children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                            color: const Color.fromRGBO(255, 255, 255, .15),
                            borderRadius: BorderRadius.circular(18)),
                        child: const Icon(Icons.apartment, color: Colors.white, size: 40),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(c['nombre'].toString(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900)),
                          if (dir.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(dir,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white70, fontSize: 17)),
                            ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(color: kNaranja, borderRadius: BorderRadius.circular(20)),
                            child: Text(n == 1 ? '1 unidad' : '$n unidades',
                                style: const TextStyle(color: kAzul, fontSize: 17, fontWeight: FontWeight.w900)),
                          ),
                        ]),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.white, size: 34),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Menú de módulos del consorcio elegido
// =====================================================================
class _Modulo {
  final String titulo;
  final IconData icono;
  final List<Color> colores;
  final Widget Function() pantalla;
  const _Modulo(this.titulo, this.icono, this.colores, this.pantalla);
}

class ConsorcioMenu extends StatefulWidget {
  final int id;
  const ConsorcioMenu({super.key, required this.id});

  @override
  State<ConsorcioMenu> createState() => _ConsorcioMenuState();
}

class _ConsorcioMenuState extends State<ConsorcioMenu> {
  String _nombre = '';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final c = await Db.one('consorcios', widget.id);
    if (mounted) setState(() => _nombre = (c?['nombre'] ?? '').toString());
  }

  Future<void> _ir(_Modulo m) async {
    consorcioActivo.value = widget.id;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => m.pantalla()));
    await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final modulos = <_Modulo>[
      _Modulo('Datos y unidades', Icons.apartment, const [Color(0xFF2F6FD6), Color(0xFF0D47A1)],
          () => ConsorcioDetalle(id: widget.id)),
      _Modulo('Propietarios', Icons.groups, const [Color(0xFF3EDDD0), Color(0xFF0597A8)],
          () => const PropietariosScreen()),
      _Modulo('Inspecciones', Icons.fact_check, const [Color(0xFF42A5F5), Color(0xFF1565C0)],
          () => const InspeccionesScreen()),
      _Modulo('Órdenes de trabajo', Icons.build, const [Color(0xFFB45CF5), Color(0xFF5E1BB0)],
          () => const OrdenesScreen()),
      _Modulo('Gastos y facturas', Icons.receipt_long, const [Color(0xFF7ED957), Color(0xFF2E9E34)],
          () => const GastosScreen()),
      _Modulo('Ingresos', Icons.savings, const [Color(0xFF66CC5A), Color(0xFF2A9A33)],
          () => const IngresosScreen()),
      _Modulo('Movimiento de fondos', Icons.account_balance, const [Color(0xFF86DD4A), Color(0xFF2E9E1B)],
          () => const FondosScreen()),
      _Modulo('Informe gastos e ingresos', Icons.picture_as_pdf, const [Color(0xFF4DD9E0), Color(0xFF0FA3C6)],
          () => const InformeFinancieroScreen()),
      _Modulo('Liquidación de expensas', Icons.calculate, const [Color(0xFF6C5CFF), Color(0xFF3F3FC0)],
          () => const LiquidacionScreen()),
      _Modulo('Reclamos vecinales', Icons.record_voice_over, const [Color(0xFF5ED8B0), Color(0xFF2E9E85)],
          () => const ReclamosScreen()),
      _Modulo('Consulta rápida', Icons.search, const [Color(0xFFFFB74D), Color(0xFFE65100)],
          () => const ConsultaScreen()),
      _Modulo('Plantillas de mensajes', Icons.chat, const [Color(0xFF26A69A), Color(0xFF00695C)],
          () => const PlantillasScreen()),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              color: const Color(0xFF1B4F9C),
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(_kLogo, width: 94, height: 94, fit: BoxFit.cover),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_nombre,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    const Text('Consorcios Field · Administración en Terreno',
                        style: TextStyle(color: kNaranja, fontSize: 16, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ]),
            ),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(14),
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.28,
              children: [for (final m in modulos) _Baldosa(m: m, onTap: () => _ir(m))],
            ),
          ],
        ),
      ),
    );
  }
}

class _Baldosa extends StatelessWidget {
  final _Modulo m;
  final VoidCallback onTap;
  const _Baldosa({required this.m, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const alturas = [.28, .5, .36, .64, .46, .58];
    return Material(
      borderRadius: BorderRadius.circular(26),
      elevation: 4,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: m.colores, begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: LayoutBuilder(builder: (c, box) {
            return Stack(children: [
              Positioned(
                right: 6,
                bottom: 0,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (final a in alturas)
                    Container(
                      width: 22,
                      height: box.maxHeight * a,
                      margin: const EdgeInsets.only(left: 6),
                      decoration: const BoxDecoration(
                        color: Color.fromRGBO(255, 255, 255, .13),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
                      ),
                    ),
                ]),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Center(child: Icon(m.icono, size: 64, color: Colors.white))),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Expanded(
                        child: Text(m.titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900, height: 1.05)),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                        child: const Icon(Icons.chevron_right, color: Colors.white, size: 24),
                      ),
                    ]),
                  ]),
                ),
              ),
            ]);
          }),
        ),
      ),
    );
  }
}
