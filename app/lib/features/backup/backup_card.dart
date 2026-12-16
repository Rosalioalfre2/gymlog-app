import 'dart:io';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme.dart';
import 'backup_service.dart';
import 'drive_gateway.dart';

const _meses = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic', //
];

const _mesesEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

/// "10 dic 2026, 8:42 pm" / "Dec 10, 2026, 8:42 pm"
String formatBackupDate(DateTime d, {String lang = 'es'}) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  final ampm = d.hour < 12 ? 'am' : 'pm';
  if (lang == 'en') {
    return '${_mesesEn[d.month - 1]} ${d.day}, ${d.year}, $h:$m $ampm';
  }
  return '${d.day} ${_meses[d.month - 1]} ${d.year}, $h:$m $ampm';
}

String formatSize(int bytes) => bytes < 1024 * 1024
    ? '${(bytes / 1024).ceil()} KB'
    : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

/// Tarjeta "Respaldo en Google Drive" de Ajustes.
class BackupCard extends StatefulWidget {
  const BackupCard({
    super.key,
    required this.service,
    required this.gateway,
    this.onRestored,
  });

  final BackupService service;
  final DriveGateway gateway;

  /// Tras restaurar la base ya está reemplazada; el host debe recargar datos.
  final VoidCallback? onRestored;

  @override
  State<BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<BackupCard> {
  DateTime? _last;
  String? _busy;
  String? _message;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _loadLast();
  }

  Future<void> _loadLast() async {
    final d = await widget.service.lastBackup();
    if (mounted) setState(() => _last = d);
  }

  String _describe(AppLocalizations l10n, Object e, String action) =>
      switch (e) {
        DriveNotConfigured() => l10n.backupErrNotConfigured,
        DriveAuthCancelled() => l10n.backupErrAuthCancelled,
        BackupException() => e.message,
        SocketException() => l10n.backupErrNoInternet,
        _ => l10n.backupErrAction(action),
      };

  Future<void> _run(
    String busy,
    String action,
    Future<String> Function() job,
  ) async {
    final l10n = l10nOf(context);
    setState(() {
      _busy = busy;
      _message = null;
    });
    try {
      final ok = await job();
      if (!mounted) return;
      setState(() {
        _message = ok;
        _isError = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _message = _describe(l10n, e, action);
        _isError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _backup() {
    final l10n = l10nOf(context);
    return _run(l10n.backupUploading, l10n.backupActionBackup, () async {
      final zip = await widget.service.createBackup();
      try {
        await widget.gateway.upload(zip);
      } finally {
        if (await zip.exists()) await zip.delete();
      }
      await widget.service.markBackedUp();
      await _loadLast();
      return l10n.backupDone;
    });
  }

  Future<void> _pickRestore() async {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    setState(() {
      _busy = l10n.backupSearching;
      _message = null;
    });
    final List<DriveBackup> list;
    try {
      list = await widget.gateway.listBackups();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = null;
        _message = _describe(l10n, e, l10n.backupActionSearch);
        _isError = true;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = null;
      if (list.isEmpty) {
        _message = l10n.backupNoneInDrive;
        _isError = false;
      }
    });
    if (list.isEmpty) return;
    final chosen = await showModalBottomSheet<DriveBackup>(
      context: context,
      backgroundColor: GymColors.tarjeta,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.backupChooseTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final b in list)
              ListTile(
                minTileHeight: 56,
                title: Text(formatBackupDate(b.modified.toLocal(), lang: lang)),
                subtitle: Text(formatSize(b.size)),
                onTap: () => Navigator.pop(context, b),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    final formattedDate = formatBackupDate(
      chosen.modified.toLocal(),
      lang: lang,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: GymColors.tarjeta2,
        title: Text(l10n.backupRestoreDialogTitle),
        content: Text(l10n.backupRestoreDialogBody(formattedDate)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.restore),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(l10n.restoring, l10n.backupActionRestore, () async {
      final zip = await widget.gateway.download(chosen, widget.service.workDir);
      try {
        await widget.service.restoreBackup(zip);
      } finally {
        if (await zip.exists()) await zip.delete();
      }
      widget.onRestored?.call();
      return l10n.backupRestored;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = langOf(context);
    final busy = _busy != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            l10n.backupTitle,
            style: const TextStyle(color: GymColors.textoTenue, fontSize: 14),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: GymColors.tarjeta,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.backupDescription,
                style: const TextStyle(fontSize: 15, height: 1.35),
              ),
              const SizedBox(height: 12),
              Text(
                _last == null
                    ? l10n.backupNever
                    : l10n.backupLast(formatBackupDate(_last!, lang: lang)),
                style: const TextStyle(
                  color: GymColors.textoTenue,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: busy ? null : _backup,
                  style: FilledButton.styleFrom(
                    backgroundColor: GymColors.acento,
                    foregroundColor: GymColors.sobreAcento,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    l10n.backupNow,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: busy ? null : _pickRestore,
                  style: FilledButton.styleFrom(
                    backgroundColor: GymColors.tarjeta2,
                    foregroundColor: GymColors.texto,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    l10n.restoreFromDrive,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (busy)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Semantics(
                    liveRegion: true,
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 12),
                        Text(_busy!),
                      ],
                    ),
                  ),
                ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: _isError
                            ? Theme.of(context).colorScheme.error
                            : GymColors.acento,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
