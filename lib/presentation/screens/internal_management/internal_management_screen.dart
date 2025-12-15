import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/internal_management_providers.dart';
import '../../../domain/entities/collaborator.dart';
import '../../../domain/entities/department.dart';
import '../../../domain/entities/project.dart';
import '../../../domain/entities/project_member.dart';
import '../../widgets/sidebar_widget.dart';
import 'dia_inhabil_dialogs.dart';

class InternalManagementScreen extends ConsumerWidget {
  const InternalManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        body: Row(
          children: [
            const SidebarWidget(currentRoute: '/internal-management'),
            Expanded(
              child: Container(
                color: Colors.grey[50],
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 64,
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Row(
                              children: [
                                Text(
                                  'Gestión Interna',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 20,
                                    color: Colors.grey[800],
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  Icons.apartment_rounded,
                                  color: colorScheme.primary,
                                ),
                              ],
                            ),
                          ),
                          TabBar(
                            labelColor: Theme.of(context).primaryColor,
                            unselectedLabelColor: Colors.grey[600],
                            indicatorColor: Theme.of(context).primaryColor,
                            indicatorWeight: 3,
                            labelStyle: const TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            unselectedLabelStyle: const TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            tabs: const [
                              Tab(
                                icon: Icon(Icons.people_alt_rounded),
                                text: 'Colaboradores',
                              ),
                              Tab(
                                icon: Icon(Icons.account_tree_rounded),
                                text: 'Departamentos',
                              ),
                              Tab(
                                icon: Icon(Icons.work_rounded),
                                text: 'Proyectos',
                              ),
                              Tab(
                                icon: Icon(Icons.event_busy_rounded),
                                text: 'Días inhábiles',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          const _CollaboratorsTab(),
                          const _DepartmentsTab(),
                          const _ProjectsTab(),
                          const _DiasInhabilesTab(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

 }

class _CollaboratorsTab extends ConsumerStatefulWidget {
  const _CollaboratorsTab();

  @override
  ConsumerState<_CollaboratorsTab> createState() => _CollaboratorsTabState();
}

class _CollaboratorsTabState extends ConsumerState<_CollaboratorsTab> {
  final TextEditingController _searchController = TextEditingController();
  String? _query;
  int? _departmentId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applySearch() {
    setState(() {
      final q = _searchController.text.trim();
      _query = q.isEmpty ? null : q;
    });
  }

  void _clearSearchAndFilters() {
    setState(() {
      _searchController.clear();
      _query = null;
      _departmentId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final params = (query: _query, departmentId: _departmentId);
    final collaboratorsAsync = ref.watch(collaboratorsProvider(params));
    final departmentsAsync = ref.watch(collaboratorDepartmentsProvider);

    return Column(
      children: [
        // Fila 1: Título y botones de acción
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text(
                'Colaboradores',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(collaboratorsProvider(params)),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refrescar'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () => _showUpsertCollaboratorDialog(
                  context: context,
                  ref: ref,
                  refreshParams: params,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nuevo'),
              ),
            ],
          ),
        ),
        // Fila 2: Búsqueda y filtros
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Buscar por nombre o correo',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (_) => _applySearch(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: departmentsAsync.when(
                  data: (departments) {
                    return DropdownButtonFormField<int>(
                      value: _departmentId,
                      decoration: const InputDecoration(
                        labelText: 'Departamento',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<int>(
                          value: null,
                          child: Text('Todos'),
                        ),
                        ...departments.map(
                          (e) => DropdownMenuItem<int>(
                            value: e.key,
                            child: Text(e.value),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _departmentId = value;
                        });
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  error: (_, __) => DropdownButtonFormField<int>(
                    value: null,
                    decoration: const InputDecoration(
                      labelText: 'Departamento',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem<int>(
                        value: null,
                        child: Text('Todos'),
                      ),
                    ],
                    onChanged: (_) {},
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _applySearch,
                child: const Text('Buscar'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _clearSearchAndFilters,
                child: const Text('Limpiar'),
              ),
            ],
          ),
        ),
        Expanded(
          child: collaboratorsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Text(
                'Error al cargar colaboradores: $error',
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ),
            data: (collaborators) {
              if (collaborators.isEmpty) {
                return Center(
                  child: Text(
                    'No hay colaboradores',
                    style: theme.textTheme.titleMedium,
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: collaborators.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final c = collaborators[index];
                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ExpansionTile(
                      title: Text(
                        c.nombre,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        _subtitleFor(c),
                        style: const TextStyle(fontFamily: 'Roboto'),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showUpsertCollaboratorDialog(
                              context: context,
                              ref: ref,
                              collaborator: c,
                              refreshParams: params,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Eliminar',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _showDeleteCollaboratorDialog(
                              context: context,
                              ref: ref,
                              collaborator: c,
                              refreshParams: params,
                            ),
                          ),
                        ],
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        _FieldRow(label: 'Nombre', value: c.nombre),
                        _FieldRow(label: 'Departamento', value: c.departamentoNombre),
                        _FieldRow(label: 'Correo', value: c.correo),
                        _FieldRow(label: 'Fecha de ingreso', value: _formatDateLabel(c.fechaIngreso)),
                        _FieldRow(
                          label: 'Días de vacaciones restantes',
                          value: c.diasVacacionesRestantes?.toString() ?? '',
                        ),
                        _FieldRow(label: 'Teléfono', value: c.telefono),
                        _FieldRow(label: 'Fecha de nacimiento', value: _formatDateLabel(c.fechaNacimiento)),
                        _FieldRow(label: 'Tipo de contrato', value: c.tipoContrato),
                        _FieldRow(label: 'Puesto', value: c.puesto),
                        _FieldRow(label: 'Ubicación', value: c.ubicacion),
                        _FieldRow(label: 'Dirección', value: c.direccion),
                        _FieldRow(label: 'CP', value: c.cp),
                        _FieldRow(label: 'Número de seguro social', value: c.numeroSeguroSocial),
                        _FieldRow(label: 'RFC', value: c.rfc),
                        _FieldRow(label: 'CURP', value: c.curp),
                        _FieldRow(label: 'Estado civil', value: c.estadoCivil),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  static String _subtitleFor(Collaborator c) {
    final dept = c.departamentoNombre.trim().isEmpty ? 'Sin departamento' : c.departamentoNombre;
    final correo = c.correo.trim().isEmpty ? 'Sin correo' : c.correo;
    return '$dept • $correo';
  }
}

String _formatDateLabel(DateTime? date) {
  if (date == null) return '';
  final dd = date.day.toString().padLeft(2, '0');
  final mm = date.month.toString().padLeft(2, '0');
  final yyyy = date.year.toString();
  return '$dd/$mm/$yyyy';
}

Future<void> _showDeleteCollaboratorDialog({
  required BuildContext context,
  required WidgetRef ref,
  required Collaborator collaborator,
  required ({String? query, int? departmentId}) refreshParams,
}) async {
  final theme = Theme.of(context);
  final deleteCollaborator = ref.read(deleteCollaboratorProvider);

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Eliminar colaborador'),
      content: Text('¿Deseas eliminar a ${collaborator.nombre}?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.of(dialogContext).pop();
            try {
              await deleteCollaborator(collaborator.id);
              ref.invalidate(collaboratorsProvider(refreshParams));
              ref.invalidate(collaboratorsListProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Colaborador eliminado')),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error al eliminar: $e'),
                    backgroundColor: theme.colorScheme.error,
                  ),
                );
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
}

Future<void> _showUpsertCollaboratorDialog({
  required BuildContext context,
  required WidgetRef ref,
  required ({String? query, int? departmentId}) refreshParams,
  Collaborator? collaborator,
}) async {
  final theme = Theme.of(context);
  final isEdit = collaborator != null;

  final nombreController = TextEditingController(text: collaborator?.nombre ?? '');
  final correoController = TextEditingController(text: collaborator?.correo ?? '');
  final telefonoController = TextEditingController(text: collaborator?.telefono ?? '');
  final tipoContratoController = TextEditingController(text: collaborator?.tipoContrato ?? '');
  final puestoController = TextEditingController(text: collaborator?.puesto ?? '');
  final ubicacionController = TextEditingController(text: collaborator?.ubicacion ?? '');
  final direccionController = TextEditingController(text: collaborator?.direccion ?? '');
  final cpController = TextEditingController(text: collaborator?.cp ?? '');
  final nssController = TextEditingController(text: collaborator?.numeroSeguroSocial ?? '');
  final rfcController = TextEditingController(text: collaborator?.rfc ?? '');
  final curpController = TextEditingController(text: collaborator?.curp ?? '');
  final estadoCivilController = TextEditingController(text: collaborator?.estadoCivil ?? '');
  final diasVacacionesController = TextEditingController(
    text: collaborator?.diasVacacionesRestantes?.toString() ?? '',
  );

  DateTime? fechaIngreso = collaborator?.fechaIngreso;
  DateTime? fechaNacimiento = collaborator?.fechaNacimiento;
  int? departamentoId = collaborator?.departamentoId;

  final departmentsAsync = await ref.read(collaboratorDepartmentsProvider.future);

  Future<void> pickDate({
    required DateTime? initial,
    required ValueChanged<DateTime?> onChanged,
  }) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 5),
      locale: const Locale('es', 'MX'),
    );
    onChanged(selected);
  }

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(isEdit ? 'Editar colaborador' : 'Nuevo colaborador'),
            content: SizedBox(
              width: 720,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nombreController,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: departamentoId,
                      decoration: const InputDecoration(labelText: 'Departamento'),
                      items: departmentsAsync
                          .map(
                            (e) => DropdownMenuItem<int>(
                              value: e.key,
                              child: Text(e.value),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => departamentoId = value),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: correoController,
                      decoration: const InputDecoration(labelText: 'Correo'),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => pickDate(
                              initial: fechaIngreso,
                              onChanged: (d) => setState(() => fechaIngreso = d),
                            ),
                            icon: const Icon(Icons.event_rounded),
                            label: Text(
                              fechaIngreso == null
                                  ? 'Fecha de ingreso'
                                  : 'Ingreso: ${_formatDateLabel(fechaIngreso)}',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => pickDate(
                              initial: fechaNacimiento,
                              onChanged: (d) => setState(() => fechaNacimiento = d),
                            ),
                            icon: const Icon(Icons.cake_rounded),
                            label: Text(
                              fechaNacimiento == null
                                  ? 'Fecha de nacimiento'
                                  : 'Nacimiento: ${_formatDateLabel(fechaNacimiento)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: diasVacacionesController,
                      decoration: const InputDecoration(labelText: 'Días de vacaciones restantes'),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: telefonoController,
                      decoration: const InputDecoration(labelText: 'Teléfono'),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: tipoContratoController,
                      decoration: const InputDecoration(labelText: 'Tipo de contrato'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: puestoController,
                      decoration: const InputDecoration(labelText: 'Puesto'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ubicacionController,
                      decoration: const InputDecoration(labelText: 'Ubicación'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: direccionController,
                      decoration: const InputDecoration(labelText: 'Dirección'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: cpController,
                      decoration: const InputDecoration(labelText: 'CP'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nssController,
                      decoration: const InputDecoration(labelText: 'Número de seguro social'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: rfcController,
                      decoration: const InputDecoration(labelText: 'RFC'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: curpController,
                      decoration: const InputDecoration(labelText: 'CURP'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: estadoCivilController,
                      decoration: const InputDecoration(labelText: 'Estado civil'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final nombre = nombreController.text.trim();
                  if (nombre.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('El nombre es requerido')),
                    );
                    return;
                  }

                  final diasVacaciones = int.tryParse(diasVacacionesController.text.trim());
                  final deptName = departamentoId != null
                      ? (departmentsAsync.firstWhere(
                          (e) => e.key == departamentoId,
                          orElse: () => const MapEntry(0, ''),
                        ).value)
                      : '';

                  final model = Collaborator(
                    id: collaborator?.id ?? 0,
                    nombre: nombre,
                    departamentoId: departamentoId,
                    departamentoNombre: deptName,
                    correo: correoController.text.trim(),
                    fechaIngreso: fechaIngreso,
                    diasVacacionesRestantes: diasVacaciones,
                    telefono: telefonoController.text.trim(),
                    fechaNacimiento: fechaNacimiento,
                    tipoContrato: tipoContratoController.text.trim(),
                    puesto: puestoController.text.trim(),
                    ubicacion: ubicacionController.text.trim(),
                    direccion: direccionController.text.trim(),
                    cp: cpController.text.trim(),
                    numeroSeguroSocial: nssController.text.trim(),
                    rfc: rfcController.text.trim(),
                    curp: curpController.text.trim(),
                    estadoCivil: estadoCivilController.text.trim(),
                  );

                  try {
                    if (isEdit) {
                      final updateCollaborator = ref.read(updateCollaboratorProvider);
                      await updateCollaborator(model);
                    } else {
                      final createCollaborator = ref.read(createCollaboratorProvider);
                      await createCollaborator(model);
                    }
                    ref.invalidate(collaboratorsProvider(refreshParams));
                    ref.invalidate(collaboratorsListProvider);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isEdit ? 'Colaborador actualizado' : 'Colaborador creado'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error al guardar: $e'),
                          backgroundColor: theme.colorScheme.error,
                        ),
                      );
                    }
                  }
                },
                child: Text(isEdit ? 'Guardar' : 'Crear'),
              ),
            ],
          );
        },
      );
    },
  );

  nombreController.dispose();
  correoController.dispose();
  telefonoController.dispose();
  tipoContratoController.dispose();
  puestoController.dispose();
  ubicacionController.dispose();
  direccionController.dispose();
  cpController.dispose();
  nssController.dispose();
  rfcController.dispose();
  curpController.dispose();
  estadoCivilController.dispose();
  diasVacacionesController.dispose();
}

class _FieldRow extends StatelessWidget {
  final String label;
  final String value;

  const _FieldRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (value.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 220,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _DepartmentsTab extends ConsumerWidget {
  const _DepartmentsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final departmentsAsync = ref.watch(departmentsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text(
                'Departamentos',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(departmentsProvider),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refrescar'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () => _showUpsertDepartmentDialog(
                  context: context,
                  ref: ref,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nuevo'),
              ),
            ],
          ),
        ),
        Expanded(
          child: departmentsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Text(
                'Error al cargar departamentos: $error',
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ),
            data: (departments) {
              if (departments.isEmpty) {
                return Center(
                  child: Text(
                    'No hay departamentos',
                    style: theme.textTheme.titleMedium,
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: departments.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final dept = departments[index];
                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      title: Text(
                        dept.nombre,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        'Líder: ${dept.liderNombre}',
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showUpsertDepartmentDialog(
                              context: context,
                              ref: ref,
                              department: dept,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Eliminar',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _showDeleteDepartmentDialog(
                              context: context,
                              ref: ref,
                              department: dept,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

Future<void> _showDeleteDepartmentDialog({
  required BuildContext context,
  required WidgetRef ref,
  required Department department,
}) async {
  final theme = Theme.of(context);
  final deleteDepartment = ref.read(deleteDepartmentProvider);

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Eliminar departamento'),
      content: Text('¿Deseas eliminar el departamento "${department.nombre}"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.of(dialogContext).pop();
            try {
              await deleteDepartment(department.id);
              ref.invalidate(departmentsProvider);
              ref.invalidate(collaboratorDepartmentsProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Departamento eliminado')),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error al eliminar: $e'),
                    backgroundColor: theme.colorScheme.error,
                  ),
                );
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
}

Future<void> _showUpsertDepartmentDialog({
  required BuildContext context,
  required WidgetRef ref,
  Department? department,
}) async {
  final theme = Theme.of(context);
  final isEdit = department != null;

  final nombreController = TextEditingController(text: department?.nombre ?? '');
  int? liderId = department?.liderId;

  final collaboratorsAsync = await ref.read(collaboratorsListProvider.future);

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(isEdit ? 'Editar departamento' : 'Nuevo departamento'),
            content: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nombreController,
                    decoration: const InputDecoration(labelText: 'Nombre del departamento'),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: liderId,
                    decoration: const InputDecoration(labelText: 'Líder del departamento'),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('Sin líder'),
                      ),
                      ...collaboratorsAsync.map(
                        (e) => DropdownMenuItem<int>(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      ),
                    ],
                    onChanged: (value) => setState(() => liderId = value),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final nombre = nombreController.text.trim();
                  if (nombre.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('El nombre es requerido')),
                    );
                    return;
                  }

                  final liderNombre = liderId != null
                      ? (collaboratorsAsync.firstWhere(
                          (e) => e.key == liderId,
                          orElse: () => const MapEntry(0, ''),
                        ).value)
                      : '';

                  final model = Department(
                    id: department?.id ?? 0,
                    nombre: nombre,
                    liderId: liderId,
                    liderNombre: liderNombre,
                  );

                  try {
                    if (isEdit) {
                      final updateDepartment = ref.read(updateDepartmentProvider);
                      await updateDepartment(model);
                    } else {
                      final createDepartment = ref.read(createDepartmentProvider);
                      await createDepartment(model);
                    }
                    ref.invalidate(departmentsProvider);
                    ref.invalidate(collaboratorDepartmentsProvider);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isEdit ? 'Departamento actualizado' : 'Departamento creado'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error al guardar: $e'),
                          backgroundColor: theme.colorScheme.error,
                        ),
                      );
                    }
                  }
                },
                child: Text(isEdit ? 'Guardar' : 'Crear'),
              ),
            ],
          );
        },
      );
    },
  );

  nombreController.dispose();
}

class _ProjectsTab extends ConsumerStatefulWidget {
  const _ProjectsTab();

  @override
  ConsumerState<_ProjectsTab> createState() => _ProjectsTabState();
}

class _ProjectsTabState extends ConsumerState<_ProjectsTab> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Project> _filterProjects(List<Project> projects) {
    if (_searchQuery.isEmpty) {
      return projects;
    }
    
    final query = _searchQuery.toLowerCase();
    return projects.where((project) {
      final nombre = project.nombre.toLowerCase();
      final cliente = project.cliente.toLowerCase();
      return nombre.contains(query) || cliente.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projectsAsync = ref.watch(projectsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text(
                'Proyectos',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(projectsProvider),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refrescar'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () => _showUpsertProjectDialog(
                  context: context,
                  ref: ref,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nuevo'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Buscar por nombre de proyecto o cliente...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
        ),
        Expanded(
          child: projectsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Text(
                'Error al cargar proyectos: $error',
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ),
            data: (projects) {
              final filteredProjects = _filterProjects(projects);
              
              if (filteredProjects.isEmpty) {
                return Center(
                  child: Text(
                    _searchQuery.isEmpty ? 'No hay proyectos' : 'No se encontraron proyectos',
                    style: theme.textTheme.titleMedium,
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: filteredProjects.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final project = filteredProjects[index];
                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ExpansionTile(
                      title: Text(
                        project.nombre,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            'Cliente: ${project.cliente}',
                            style: const TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PM: ${project.pmNombre.isEmpty ? "Sin asignar" : project.pmNombre}',
                            style: const TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14,
                            ),
                          ),
                          if (project.integrantes.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Integrantes: ${project.integrantes.length}',
                              style: const TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showUpsertProjectDialog(
                              context: context,
                              ref: ref,
                              project: project,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Eliminar',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _showDeleteProjectDialog(
                              context: context,
                              ref: ref,
                              project: project,
                            ),
                          ),
                        ],
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Text(
                                'Integrantes del proyecto',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: Colors.grey[700],
                                ),
                              ),
                              const Spacer(),
                              ElevatedButton.icon(
                                onPressed: () => _showAddProjectMemberDialog(
                                  context: context,
                                  ref: ref,
                                  projectId: project.id,
                                ),
                                icon: const Icon(Icons.person_add_rounded, size: 16),
                                label: const Text('Agregar'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  textStyle: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (project.integrantes.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'No hay integrantes asignados',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                                color: Colors.grey,
                              ),
                            ),
                          )
                        else
                          ...project.integrantes.map((member) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.person_outline,
                                    size: 18,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          member.colaboradorNombre,
                                          style: const TextStyle(
                                            fontFamily: 'Roboto',
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Rol: ${member.rolEnProyecto}',
                                          style: const TextStyle(
                                            fontFamily: 'Roboto',
                                            fontSize: 13,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 18),
                                    tooltip: 'Editar',
                                    onPressed: () => _showEditProjectMemberDialog(
                                      context: context,
                                      ref: ref,
                                      member: member,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    tooltip: 'Eliminar',
                                    onPressed: () => _showDeleteProjectMemberDialog(
                                      context: context,
                                      ref: ref,
                                      member: member,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

Future<void> _showDeleteProjectDialog({
  required BuildContext context,
  required WidgetRef ref,
  required Project project,
}) async {
  final theme = Theme.of(context);
  final deleteProject = ref.read(deleteProjectProvider);

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Eliminar proyecto'),
      content: Text('¿Deseas eliminar el proyecto "${project.nombre}"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.of(dialogContext).pop();
            try {
              await deleteProject(project.id);
              ref.invalidate(projectsProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Proyecto eliminado')),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error al eliminar: $e'),
                    backgroundColor: theme.colorScheme.error,
                  ),
                );
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
}

Future<void> _showUpsertProjectDialog({
  required BuildContext context,
  required WidgetRef ref,
  Project? project,
}) async {
  final theme = Theme.of(context);
  final isEdit = project != null;

  final nombreController = TextEditingController(text: project?.nombre ?? '');
  final clienteController = TextEditingController(text: project?.cliente ?? '');
  int? pmId = project?.pmId;

  final collaboratorsAsync = await ref.read(collaboratorsListProvider.future);

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(isEdit ? 'Editar proyecto' : 'Nuevo proyecto'),
            content: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nombreController,
                    decoration: const InputDecoration(labelText: 'Nombre del proyecto'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: clienteController,
                    decoration: const InputDecoration(labelText: 'Cliente'),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: pmId,
                    decoration: const InputDecoration(labelText: 'Project Manager'),
                    items: collaboratorsAsync.map(
                      (e) => DropdownMenuItem<int>(
                        value: e.key,
                        child: Text(e.value),
                      ),
                    ).toList(),
                    onChanged: (value) => setState(() => pmId = value),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final nombre = nombreController.text.trim();
                  if (nombre.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('El nombre es requerido')),
                    );
                    return;
                  }

                  final cliente = clienteController.text.trim();
                  if (cliente.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('El cliente es requerido')),
                    );
                    return;
                  }

                  if (!isEdit && pmId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Debes asignar un Project Manager')),
                    );
                    return;
                  }

                  final pmNombre = pmId != null
                      ? (collaboratorsAsync.firstWhere(
                          (e) => e.key == pmId,
                          orElse: () => const MapEntry(0, ''),
                        ).value)
                      : '';

                  final model = Project(
                    id: project?.id ?? 0,
                    nombre: nombre,
                    cliente: cliente,
                    pmId: pmId ?? 0,
                    pmNombre: pmNombre,
                  );

                  try {
                    if (isEdit) {
                      final updateProject = ref.read(updateProjectProvider);
                      await updateProject(model);
                    } else {
                      final createProject = ref.read(createProjectProvider);
                      await createProject(model);
                    }
                    ref.invalidate(projectsProvider);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isEdit ? 'Proyecto actualizado' : 'Proyecto creado'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error al guardar: $e'),
                          backgroundColor: theme.colorScheme.error,
                        ),
                      );
                    }
                  }
                },
                child: Text(isEdit ? 'Guardar' : 'Crear'),
              ),
            ],
          );
        },
      );
    },
  );

  nombreController.dispose();
  clienteController.dispose();
}

Future<void> _showAddProjectMemberDialog({
  required BuildContext context,
  required WidgetRef ref,
  required int projectId,
}) async {
  final theme = Theme.of(context);
  
  int? colaboradorId;
  final rolController = TextEditingController();

  final collaboratorsAsync = await ref.read(collaboratorsListProvider.future);

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Agregar integrante al proyecto'),
            content: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    value: colaboradorId,
                    decoration: const InputDecoration(labelText: 'Colaborador'),
                    items: collaboratorsAsync.map(
                      (e) => DropdownMenuItem<int>(
                        value: e.key,
                        child: Text(e.value),
                      ),
                    ).toList(),
                    onChanged: (value) => setState(() => colaboradorId = value),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: rolController,
                    decoration: const InputDecoration(labelText: 'Rol en el proyecto'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (colaboradorId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Selecciona un colaborador')),
                    );
                    return;
                  }

                  final rol = rolController.text.trim();
                  if (rol.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('El rol es requerido')),
                    );
                    return;
                  }

                  final colaboradorNombre = collaboratorsAsync.firstWhere(
                    (e) => e.key == colaboradorId,
                    orElse: () => const MapEntry(0, ''),
                  ).value;

                  final member = ProjectMember(
                    id: 0,
                    proyectoId: projectId,
                    colaboradorId: colaboradorId!,
                    colaboradorNombre: colaboradorNombre,
                    rolEnProyecto: rol,
                    fechaAsignacion: DateTime.now(),
                  );

                  try {
                    final addMember = ref.read(addProjectMemberProvider);
                    await addMember(member);
                    ref.invalidate(projectsProvider);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Integrante agregado')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error al agregar: $e'),
                          backgroundColor: theme.colorScheme.error,
                        ),
                      );
                    }
                  }
                },
                child: const Text('Agregar'),
              ),
            ],
          );
        },
      );
    },
  );

  rolController.dispose();
}

Future<void> _showEditProjectMemberDialog({
  required BuildContext context,
  required WidgetRef ref,
  required ProjectMember member,
}) async {
  final theme = Theme.of(context);
  
  final colaboradorController = TextEditingController(text: member.colaboradorNombre);
  final rolController = TextEditingController(text: member.rolEnProyecto);

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Editar integrante'),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: colaboradorController,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Colaborador',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: rolController,
                decoration: const InputDecoration(labelText: 'Rol en el proyecto'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final rol = rolController.text.trim();
              if (rol.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('El rol es requerido')),
                );
                return;
              }

              final updatedMember = ProjectMember(
                id: member.id,
                proyectoId: member.proyectoId,
                colaboradorId: member.colaboradorId,
                colaboradorNombre: member.colaboradorNombre,
                rolEnProyecto: rol,
                fechaAsignacion: member.fechaAsignacion,
              );

              try {
                final updateMember = ref.read(updateProjectMemberProvider);
                await updateMember(updatedMember);
                ref.invalidate(projectsProvider);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Integrante actualizado')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error al actualizar: $e'),
                      backgroundColor: theme.colorScheme.error,
                    ),
                  );
                }
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      );
    },
  );

  colaboradorController.dispose();
  rolController.dispose();
}

Future<void> _showDeleteProjectMemberDialog({
  required BuildContext context,
  required WidgetRef ref,
  required ProjectMember member,
}) async {
  final theme = Theme.of(context);
  final deleteMember = ref.read(deleteProjectMemberProvider);

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Eliminar integrante'),
      content: Text('¿Deseas eliminar a ${member.colaboradorNombre} del proyecto?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.of(dialogContext).pop();
            try {
              await deleteMember(member.id);
              ref.invalidate(projectsProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Integrante eliminado')),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error al eliminar: $e'),
                    backgroundColor: theme.colorScheme.error,
                  ),
                );
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
}

class _DiasInhabilesTab extends ConsumerWidget {
  const _DiasInhabilesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final diasInhabilesAsync = ref.watch(diasInhabilesProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text(
                'Días Inhábiles',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(diasInhabilesProvider),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refrescar'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () => showUpsertDiaInhabilDialog(
                  context: context,
                  ref: ref,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nuevo'),
              ),
            ],
          ),
        ),
        Expanded(
          child: diasInhabilesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(
              child: Text(
                'Error al cargar días inhábiles: $error',
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ),
            data: (diasInhabiles) {
              if (diasInhabiles.isEmpty) {
                return Center(
                  child: Text(
                    'No hay días inhábiles registrados',
                    style: theme.textTheme.titleMedium,
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: diasInhabiles.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final diaInhabil = diasInhabiles[index];
                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: Colors.red.shade100,
                        radius: 24,
                        child: Icon(
                          Icons.event_busy,
                          color: Colors.red.shade700,
                          size: 28,
                        ),
                      ),
                      title: Text(
                        diaInhabil.nombre,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        _formatDateLabel(diaInhabil.fecha),
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => showUpsertDiaInhabilDialog(
                              context: context,
                              ref: ref,
                              diaInhabil: diaInhabil,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Eliminar',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => showDeleteDiaInhabilDialog(
                              context: context,
                              ref: ref,
                              diaInhabil: diaInhabil,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
