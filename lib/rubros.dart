import 'package:flutter/material.dart';
import 'widgets.dart';

/// Un concepto posible dentro de un rubro, con su explicación.
class ConceptoRubro {
  final String titulo, detalle;
  const ConceptoRubro(this.titulo, this.detalle);
}

class RubroInfo {
  final int numero;
  final String nombre, resumen;
  final String? aviso, baseLegal;
  final IconData icono;
  final List<ConceptoRubro> conceptos;
  const RubroInfo(this.numero, this.nombre, this.icono, this.resumen, this.conceptos, {this.aviso, this.baseLegal});
}

/// Los 10 rubros de "Mis expensas" con sus conceptos posibles y su explicación.
const kRubrosInfo = <RubroInfo>[
  RubroInfo(
    1,
    'Remuneraciones',
    Icons.badge,
    'Sueldos y remuneraciones del personal del consorcio: encargado, personal de limpieza contratado directamente, suplentes u otros empleados.',
    [
      ConceptoRubro('Sueldo encargado', 'Remuneración mensual del encargado/a del edificio.'),
      ConceptoRubro('Sueldo personal de limpieza', 'Personal de limpieza contratado directamente por el consorcio.'),
      ConceptoRubro('Suplente', 'Reemplazos por vacaciones, licencias o enfermedad.'),
      ConceptoRubro('Cargas sociales y aportes', 'Aportes y contribuciones patronales. Deben estar discriminados.'),
      ConceptoRubro('ART', 'Seguro de riesgos del trabajo del personal.'),
      ConceptoRubro('Adicionales y otras obligaciones laborales', 'Adicionales, SAC, vacaciones y demás obligaciones laborales, discriminadas.'),
    ],
    aviso: 'Puede incluir cargas sociales, aportes, contribuciones, ART, adicionales y obligaciones laborales, siempre que estén correctamente discriminados. En la app cargá el sueldo en el monto y las cargas sociales en su campo.',
    baseLegal: 'Art. 2067, incs. f) y g), CCyC.',
  ),
  RubroInfo(
    2,
    'Servicios públicos',
    Icons.bolt,
    'Servicios necesarios para el funcionamiento del edificio y sus espacios comunes.',
    [
      ConceptoRubro('Electricidad', 'Electricidad de pasillos, hall, ascensores y bombas.'),
      ConceptoRubro('Agua corriente común', 'Agua de uso común, si corresponde.'),
      ConceptoRubro('Gas de instalaciones comunes', 'Gas de calderas o instalaciones comunes.'),
      ConceptoRubro('Otros servicios públicos', 'Otros servicios públicos vinculados al consorcio.'),
    ],
    aviso: 'No deben confundirse automáticamente con los consumos particulares de cada unidad.',
  ),
  RubroInfo(
    3,
    'Abonos de servicios',
    Icons.wifi,
    'Pagos periódicos por servicios contratados, generalmente mediante abonos mensuales.',
    [
      ConceptoRubro('Internet o telefonía', 'Abono de internet o telefonía del consorcio.'),
      ConceptoRubro('Monitoreo de alarmas', 'Abono mensual del servicio de monitoreo.'),
      ConceptoRubro('Mantenimiento de cámaras', 'Abono de mantenimiento del sistema de cámaras.'),
      ConceptoRubro('Abono de ascensores', 'Servicio de ascensores contratado por abono.'),
      ConceptoRubro('Seguridad o asistencia técnica', 'Sistemas de seguridad o asistencia técnica contratada.'),
    ],
    aviso: 'Conviene detallar qué servicio se está pagando, a qué proveedor y bajo qué contrato.',
  ),
  RubroInfo(
    4,
    'Mantenimiento de partes comunes',
    Icons.handyman,
    'Tareas habituales para conservar el edificio en condiciones adecuadas.',
    [
      ConceptoRubro('Mantenimiento de ascensores', 'Service y conservación de ascensores.'),
      ConceptoRubro('Bombas de agua', 'Mantenimiento y reparación de bombas.'),
      ConceptoRubro('Instalaciones eléctricas comunes', 'Arreglos de la instalación eléctrica de partes comunes.'),
      ConceptoRubro('Portones y accesos', 'Portones, puertas de acceso, portero eléctrico.'),
      ConceptoRubro('Techos, terrazas y desagües', 'Impermeabilización, limpieza y arreglos de techos, terrazas y desagües.'),
      ConceptoRubro('Jardines y espacios comunes', 'Jardinería y cuidado de espacios comunes.'),
    ],
    aviso: 'Es uno de los rubros directamente relacionados con la obligación del administrador de conservar las partes comunes.',
    baseLegal: 'Art. 2048 y art. 2067, inc. c), CCyC.',
  ),
  RubroInfo(
    5,
    'Reparaciones en unidades',
    Icons.home_repair_service,
    'Reparaciones realizadas dentro de departamentos, locales o unidades funcionales.',
    [
      ConceptoRubro('Reparación de instalación común dentro de una unidad', 'Elemento o instalación común que pasa por la unidad (ej: columna de agua).'),
      ConceptoRubro('Reparación cuya responsabilidad es del consorcio', 'Daños cuya responsabilidad corresponde al consorcio.'),
    ],
    aviso: 'Requiere especial atención: no toda reparación dentro de una unidad corresponde al consorcio. Si es una parte propia, normalmente la afronta el propietario.',
    baseLegal: 'Art. 2048, primer párrafo, CCyC.',
  ),
  RubroInfo(
    6,
    'Gastos bancarios',
    Icons.account_balance,
    'Costos asociados a la cuenta bancaria del consorcio.',
    [
      ConceptoRubro('Mantenimiento de cuenta', 'Costo mensual de la cuenta.'),
      ConceptoRubro('Comisiones por transferencias', 'Comisiones al transferir fondos.'),
      ConceptoRubro('Emisión de cheques', 'Costo de chequeras y cheques.'),
      ConceptoRubro('Costos de depósitos o movimientos', 'Cargos por depósitos y otros movimientos.'),
      ConceptoRubro('Otros cargos bancarios', 'Otros cargos identificables en el extracto.'),
    ],
    aviso: 'Deben poder verificarse con los extractos de la cuenta.',
  ),
  RubroInfo(
    7,
    'Limpieza',
    Icons.cleaning_services,
    'Productos, materiales y servicios destinados a la higiene de las partes comunes.',
    [
      ConceptoRubro('Detergentes y desinfectantes', 'Productos de limpieza.'),
      ConceptoRubro('Bolsas y artículos de limpieza', 'Bolsas de residuos, trapos, escobas, etc.'),
      ConceptoRubro('Limpieza de escaleras y pasillos', 'Servicio de limpieza de circulaciones comunes.'),
      ConceptoRubro('Limpieza de vidrios comunes', 'Limpieza de vidrios de partes comunes.'),
      ConceptoRubro('Servicio externo de limpieza', 'Empresa de limpieza contratada.'),
    ],
    aviso: 'Si la limpieza la realiza un empleado del consorcio, su sueldo debe figurar en Remuneraciones y no duplicarse en este rubro.',
  ),
  RubroInfo(
    8,
    'Administración',
    Icons.assignment_ind,
    'Honorarios del administrador y gastos administrativos debidamente justificados.',
    [
      ConceptoRubro('Honorarios', 'Honorarios profesionales del administrador (se muestran como recibo en la liquidación).'),
      ConceptoRubro('Liquidación de expensas', 'Servicio de confección de la liquidación.'),
      ConceptoRubro('Gestión administrativa', 'Trámites y gestiones del consorcio.'),
      ConceptoRubro('Documentación y comunicaciones', 'Notificaciones, cartas documento, comunicaciones.'),
      ConceptoRubro('Otros servicios administrativos', 'Otros servicios administrativos contratados.'),
    ],
    aviso: 'Los honorarios deben respetar lo establecido en el reglamento, la designación y las decisiones de la asamblea, según corresponda.',
    baseLegal: 'Arts. 2065 y 2067, CCyC.',
  ),
  RubroInfo(
    9,
    'Seguros',
    Icons.verified_user,
    'Primas de las pólizas contratadas para proteger al consorcio y al inmueble.',
    [
      ConceptoRubro('Seguro integral de consorcio', 'Póliza integral del consorcio.'),
      ConceptoRubro('Incendio', 'Cobertura de incendio.'),
      ConceptoRubro('Responsabilidad civil', 'Cobertura de responsabilidad civil.'),
      ConceptoRubro('Otros riesgos', 'Otros riesgos aprobados o contratados.'),
    ],
    aviso: 'Indicá la compañía y el número de póliza. El administrador tiene la obligación legal de mantener asegurado el inmueble.',
    baseLegal: 'Art. 2067, inc. h), CCyC.',
  ),
  RubroInfo(
    10,
    'Otros',
    Icons.more_horiz,
    'Categoría residual para gastos que no encajan claramente en los rubros anteriores.',
    [
      ConceptoRubro('Correo o mensajería', 'Gastos de correo, courier, mensajería.'),
      ConceptoRubro('Impresiones y papelería', 'Impresiones, fotocopias, papelería.'),
      ConceptoRubro('Certificaciones', 'Certificaciones y trámites con costo.'),
      ConceptoRubro('Gastos menores documentados', 'Gastos menores con comprobante.'),
      ConceptoRubro('Otros conceptos autorizados', 'Conceptos autorizados y relacionados con el consorcio.'),
    ],
    aviso: 'No debería utilizarse para ocultar gastos importantes o sin identificación.',
  ),
];

RubroInfo rubroInfo(int n) => kRubrosInfo[(n < 1 || n > 10 ? 10 : n) - 1];

/// Desplegable de un rubro: explicación, base legal y conceptos posibles.
/// Al tocar un concepto se despliega su explicación y se puede elegir.
class RubroAyuda extends StatefulWidget {
  final RubroInfo rubro;
  final void Function(String concepto)? onElegir;
  final String? seleccionado;
  final bool abierto;
  const RubroAyuda({super.key, required this.rubro, this.onElegir, this.seleccionado, this.abierto = false});

  @override
  State<RubroAyuda> createState() => _RubroAyudaState();
}

class _RubroAyudaState extends State<RubroAyuda> {
  final _ctl = ExpansionTileController();

  @override
  Widget build(BuildContext context) {
    final r = widget.rubro;
    return Card(
      margin: const EdgeInsets.only(top: 6, bottom: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: kAzul, width: 1.5)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          controller: _ctl,
          key: PageStorageKey('rubro_${r.numero}_${widget.abierto}'),
          initiallyExpanded: widget.abierto,
          leading: Icon(r.icono, color: kAzul),
          title: Text('¿Qué va en "${r.nombre}"?', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          subtitle: Text(widget.onElegir != null ? 'Tocá para elegir un concepto' : 'Tocá para ver conceptos y explicación'),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.resumen, style: const TextStyle(fontSize: 15)),
            if (r.aviso != null)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(8)),
                child: Text(r.aviso!, style: const TextStyle(fontSize: 14)),
              ),
            if (r.baseLegal != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Base legal: ${r.baseLegal}',
                    style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic)),
              ),
            const SizedBox(height: 8),
            const Text('Conceptos posibles', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            for (final c in r.conceptos)
              if (widget.onElegir != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: widget.seleccionado == c.titulo ? kVerde : kAzul,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        widget.onElegir!(c.titulo);
                        _ctl.collapse();
                      },
                      child: Row(children: [
                        Expanded(
                            child: Text(c.titulo,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white))),
                        Icon(widget.seleccionado == c.titulo ? Icons.check_circle : Icons.touch_app, color: Colors.white),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 3, 6, 0),
                      child: Text(c.detalle, style: const TextStyle(fontSize: 13.5, color: Colors.black87)),
                    ),
                  ]),
                )
              else
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(left: 8, bottom: 8),
                    dense: true,
                    title: Text(c.titulo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text(c.detalle, style: const TextStyle(fontSize: 14))],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Pantalla de consulta: los 10 rubros con sus conceptos y explicaciones.
class RubrosScreen extends StatelessWidget {
  const RubrosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rubros y conceptos')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        const Text('Los 10 rubros de la liquidación "Mis expensas". Tocá un rubro y luego un concepto para ver qué incluye.',
            style: TextStyle(fontSize: 15)),
        for (final r in kRubrosInfo)
          Card(
            margin: const EdgeInsets.only(top: 8),
            child: ExpansionTile(
              leading: CircleAvatar(backgroundColor: kAzul, child: Text('${r.numero}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900))),
              title: Text(r.nombre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.resumen, style: const TextStyle(fontSize: 15)),
                if (r.aviso != null)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(8)),
                    child: Text(r.aviso!, style: const TextStyle(fontSize: 14)),
                  ),
                if (r.baseLegal != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('Base legal: ${r.baseLegal}', style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic)),
                  ),
                const SizedBox(height: 6),
                for (final c in r.conceptos)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    dense: true,
                    childrenPadding: const EdgeInsets.only(left: 8, bottom: 8),
                    title: Text(c.titulo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text(c.detalle, style: const TextStyle(fontSize: 14))],
                  ),
              ],
            ),
          ),
      ]),
    );
  }
}
