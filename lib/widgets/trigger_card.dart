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
      await service.deleteTrigger(trigger.id);
    }
  }

  Future<void> _editReason(BuildContext context) async {
    final controller = TextEditingController(text: trigger.description);
    final updatedReason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Notification Reason'),
        content: TextField(
          controller: controller,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Message shown when paused',
            hintText: 'e.g., Mom is calling you!',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (updatedReason != null) {
      await service.updateTrigger(
        trigger.copyWith(description: updatedReason),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reasonText = trigger.description.trim().isNotEmpty
        ? trigger.description.trim()
        : 'No reason set — tap to add';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: trigger.isEnabled ? Colors.redAccent : Colors.grey,
          child: const Icon(
            Icons.mic,
            color: Colors.white,
          ),
        ),
        title: Text(
          trigger.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('Reason: $reasonText'),
        trailing: Switch(
          value: trigger.isEnabled,
          onChanged: (bool value) => service.toggleTrigger(trigger.id, value),
        ),
        childrenPadding: const EdgeInsets.symmetric(
          horizontal: 16.0,
          vertical: 8.0,
        ),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notification Message'),
            subtitle: Text(reasonText),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit reason',
              onPressed: () => _editReason(context),
            ),
          ),
          Row(
            children: [
              const Text('Sensitivity'),
              Expanded(
                child: Slider(
                  value: trigger.sensitivity.clamp(0.3, 0.95),
                  min: 0.3,
                  max: 0.95,
                  label: '${(trigger.sensitivity * 100).round()}%',
                  onChanged: (double value) {
                    service.updateTrigger(
                      trigger.copyWith(sensitivity: value),
                    );
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                tooltip: 'Delete trigger',
                onPressed: () => _confirmDelete(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
