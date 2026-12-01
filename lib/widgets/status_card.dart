import 'package:flutter/material.dart';

class StatusCard extends StatelessWidget {
  final bool isListening;
  final DateTime? lastDetected;
  final String? lastDetectedName;
  final String? lastReason;
  final bool isAudioPaused;

  const StatusCard({
    super.key,
    this.isListening = false,
    this.lastDetected,
    this.lastDetectedName,
    this.lastReason,
    this.isAudioPaused = false,
  });

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) {
      return 'Never';
    }
    final local = dateTime.toLocal();
    final hours = local.hour.toString().padLeft(2, '0');
    final minutes = local.minute.toString().padLeft(2, '0');
    final seconds = local.second.toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 4.0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                isListening ? Icons.mic : Icons.mic_off,
                color: isListening ? Colors.greenAccent : Colors.grey,
              ),
              title: const Text('Listening Status'),
              subtitle: Text(
                isListening
                    ? 'Monitoring horns & custom voices'
                    : 'Standby',
              ),
              trailing: Text(
                isListening ? 'Active' : 'Idle',
                style: TextStyle(
                  color: isListening ? Colors.greenAccent : Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Divider(height: 1.0),
            ListTile(
              leading: Icon(
                Icons.notifications_active,
                color: lastDetected != null ? Colors.amberAccent : Colors.grey,
              ),
              title: Text(lastDetectedName != null
                  ? 'Last Trigger: $lastDetectedName'
                  : 'Last Trigger'),
              subtitle: lastReason != null ? Text(lastReason!) : null,
              trailing: Text(
                _formatTime(lastDetected),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            const Divider(height: 1.0),
            ListTile(
              leading: Icon(
                isAudioPaused
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_filled,
                color: isAudioPaused ? Colors.orangeAccent : Colors.blueAccent,
              ),
              title: const Text('Media Playback'),
              subtitle: Text(
                isAudioPaused
                    ? 'Paused by Horn Guard'
                    : 'Normal playback',
              ),
              trailing: Text(
                isAudioPaused ? 'Paused' : 'Active',
                style: TextStyle(
                  color:
                      isAudioPaused ? Colors.orangeAccent : Colors.blueAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
