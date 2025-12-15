import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/internal_management_providers.dart';
import '../../../domain/entities/dia_inhabil.dart';

String _formatDateLabel(DateTime? date) {
  if (date == null) return '';
  final dd = date.day.toString().padLeft(2, '0');
  final mm = date.month.toString().padLeft(2, '0');
  final yyyy = date.year.toString();
  return '$dd/$mm/$yyyy';
}

Future<void> showDeleteDiaInhabilDialog({
  required BuildContext context,
  required WidgetRef ref,
  required DiaInhabil diaInhabil,
}) async {
  final theme = Theme.of(context);
  final deleteDiaInhabil = ref.read(deleteDiaInhabilProvider);

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Eliminar día inhábil'),
      content: Text('¿Deseas eliminar "${diaInhabil.nombre}"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.of(dialogContext).pop();
            try {
              await deleteDiaInhabil(diaInhabil.id);
              ref.invalidate(diasInhabilesProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Día inhábil eliminado')),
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

Future<void> showUpsertDiaInhabilDialog({
  required BuildContext context,
  required WidgetRef ref,
  DiaInhabil? diaInhabil,
}) async {
  final theme = Theme.of(context);
  final isEdit = diaInhabil != null;

  final nombreController = TextEditingController(text: diaInhabil?.nombre ?? '');
  DateTime? fecha = diaInhabil?.fecha;

  Future<void> pickDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: fecha ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
      locale: const Locale('es', 'MX'),
    );
    if (selected != null) {
      fecha = selected;
    }
  }

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(isEdit ? 'Editar día inhábil' : 'Nuevo día inhábil'),
            content: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nombreController,
                    decoration: const InputDecoration(labelText: 'Nombre del día inhábil'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await pickDate();
                      setState(() {});
                    },
                    icon: const Icon(Icons.event_rounded),
                    label: Text(
                      fecha == null
                          ? 'Seleccionar fecha'
                          : 'Fecha: ${_formatDateLabel(fecha)}',
                    ),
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

                  if (fecha == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('La fecha es requerida')),
                    );
                    return;
                  }

                  final model = DiaInhabil(
                    id: diaInhabil?.id ?? 0,
                    nombre: nombre,
                    fecha: fecha!,
                  );

                  try {
                    if (isEdit) {
                      final updateDiaInhabil = ref.read(updateDiaInhabilProvider);
                      await updateDiaInhabil(model);
                    } else {
                      final createDiaInhabil = ref.read(createDiaInhabilProvider);
                      await createDiaInhabil(model);
                    }
                    ref.invalidate(diasInhabilesProvider);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isEdit ? 'Día inhábil actualizado' : 'Día inhábil creado'),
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
