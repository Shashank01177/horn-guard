import 'package:flutter/material.dart';
import 'package:horn_stopper/models/audio_trigger.dart';
import 'package:horn_stopper/services/custom_trigger_service.dart';

class TriggerCard extends StatelessWidget {
  final AudioTrigger trigger;
  final CustomTriggerService service;

  const TriggerCard({
    super.key,
    required this.trigger,
    required this.service,
  });

  Future<void> _confirmDelete(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete Trigger'),
          content: Text('Are you sure you want to delete "${trigger.name}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      service.deleteTrigger(trigger.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      leading: CircleAvatar(
        backgroundColor: trigger.enabled ? Colors.red : Colors.grey,
        child: const Icon(
          Icons.mic,
          color: Colors.white,
        ),
      ),
      title: Text(
        trigger.name,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(trigger.description),
      trailing: Switch(
        value: trigger.enabled,
        onChanged: (_) => service.toggleTrigger(trigger.id),
      ),
      childrenPadding: const EdgeInsets.symmetric(
        horizontal: 16.0,
        vertical: 8.0,
      ),
      children: [
        Row(
          children: [
            const Text('Sensitivity'),
            Expanded(
              child: Slider(
                value: trigger.sensitivity.clamp(0.3, 0.95),
                min: 0.3,
                max: 0.95,
                label: trigger.sensitivity.toStringAsFixed(2),
                onChanged: (double value) {
                  service.updateTrigger(
                    trigger.copyWith(sensitivity: value),
                  );
                },
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              tooltip: 'Delete trigger',
              onPressed: () => _confirmDelete(context),
            ),
          ],
        ),
      ],
    );
  }
}