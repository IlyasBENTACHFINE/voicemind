import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show DataClass;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../features/synchronization/data/sync_service.dart'
    show UtcIsoSerializer;
import '../database/app_database.dart';
import '../providers.dart';

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

/// User data portability: JSON (everything), PDF (tasks & notes),
/// ICS (events). Files are written to the app's temp dir then shared via the
/// OS share sheet; nothing is uploaded.
class ExportService {
  ExportService(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  static const _ser = UtcIsoSerializer();

  Future<Map<String, dynamic>> buildJson() async {
    List<Map<String, dynamic>> rows(List<DataClass> list) =>
        list.map((r) => r.toJson(serializer: _ser)..remove('dirty')).toList();
    return {
      'format': 'voicemind-export',
      'version': 1,
      'exported_at': _clock().toUtc().toIso8601String(),
      'tasks': rows(await _db.select(_db.tasks).get()),
      'subtasks': rows(await _db.select(_db.subtasks).get()),
      'notes': rows(await _db.select(_db.notes).get()),
      'events': rows(await _db.select(_db.events).get()),
      'reminders': rows(await _db.select(_db.reminders).get()),
      'shopping_lists': rows(await _db.select(_db.shoppingLists).get()),
      'shopping_items': rows(await _db.select(_db.shoppingItems).get()),
      'captures': rows(await _db.select(_db.captures).get())
          .map((c) => c..remove('audioPath'))
          .toList(),
    };
  }

  Future<File> exportJson() async {
    final json = const JsonEncoder.withIndent('  ').convert(await buildJson());
    return _write('voicemind-export-${_stamp()}.json', utf8.encode(json));
  }

  Future<Uint8List> buildPdf() async {
    final doc = pw.Document(title: 'VoiceMind export', creator: 'VoiceMind');
    final tasks = await (_db.select(
      _db.tasks,
    )..where((t) => t.deletedAt.isNull())).get();
    final notes = await (_db.select(
      _db.notes,
    )..where((n) => n.deletedAt.isNull())).get();
    final df = DateFormat('yyyy-MM-dd HH:mm');
    doc.addPage(
      pw.MultiPage(
        build: (ctx) => [
          pw.Header(level: 0, text: 'VoiceMind — ${df.format(_clock())}'),
          pw.Header(level: 1, text: 'Tasks (${tasks.length})'),
          for (final t in tasks)
            pw.Bullet(
              text:
                  '${t.completed ? '[x]' : '[ ]'} ${t.title}'
                  '${t.dueAt != null ? '  — ${df.format(t.dueAt!)}' : ''}',
            ),
          pw.Header(level: 1, text: 'Notes (${notes.length})'),
          for (final n in notes) ...[
            pw.Text(
              n.title.isEmpty ? '—' : n.title,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Paragraph(text: n.body),
          ],
        ],
      ),
    );
    return doc.save();
  }

  Future<File> exportPdf() async =>
      _write('voicemind-${_stamp()}.pdf', await buildPdf());

  String buildIcs(List<EventRow> events) {
    final b = StringBuffer()
      ..writeln('BEGIN:VCALENDAR')
      ..writeln('VERSION:2.0')
      ..writeln('PRODID:-//VoiceMind//EN')
      ..writeln('CALSCALE:GREGORIAN');
    final utc = DateFormat("yyyyMMdd'T'HHmmss'Z'");
    final day = DateFormat('yyyyMMdd');
    for (final e in events) {
      b
        ..writeln('BEGIN:VEVENT')
        ..writeln('UID:${e.id}@voicemind')
        ..writeln('DTSTAMP:${utc.format(_clock().toUtc())}');
      if (e.allDay) {
        b
          ..writeln('DTSTART;VALUE=DATE:${day.format(e.startAt)}')
          ..writeln(
            'DTEND;VALUE=DATE:${day.format(e.startAt.add(const Duration(days: 1)))}',
          );
      } else {
        b.writeln('DTSTART:${utc.format(e.startAt.toUtc())}');
        if (e.endAt != null) b.writeln('DTEND:${utc.format(e.endAt!.toUtc())}');
      }
      if (e.recurrence != null) {
        b.writeln('RRULE:FREQ=${e.recurrence!.toUpperCase()}');
      }
      b.writeln('SUMMARY:${_icsEscape(e.title)}');
      if (e.location != null) b.writeln('LOCATION:${_icsEscape(e.location!)}');
      if (e.description != null) {
        b.writeln('DESCRIPTION:${_icsEscape(e.description!)}');
      }
      b.writeln('END:VEVENT');
    }
    b.writeln('END:VCALENDAR');
    return b.toString().replaceAll('\n', '\r\n');
  }

  Future<File> exportIcs() async {
    final events = await (_db.select(
      _db.events,
    )..where((e) => e.deletedAt.isNull())).get();
    return _write(
      'voicemind-events-${_stamp()}.ics',
      utf8.encode(buildIcs(events)),
    );
  }

  Future<void> share(File f) =>
      SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));

  static String _icsEscape(String s) => s
      .replaceAll(r'\', r'\\')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,')
      .replaceAll('\n', r'\n');

  String _stamp() => DateFormat('yyyyMMdd-HHmm').format(_clock());

  Future<File> _write(String name, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final f = File(p.join(dir.path, name));
    await f.writeAsBytes(bytes, flush: true);
    return f;
  }
}
