import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../machines/presentation/providers/machine_provider.dart';
import '../../../machines/domain/entities/machine_entity.dart';
import '../../../sensor_monitor/presentation/providers/sensor_provider.dart';
import '../../../prediction/presentation/providers/prediction_provider.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  final String? machineId;
  const ReportsScreen({super.key, this.machineId});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _selectedType = 'Health Report';
  bool _generating = false;
  String? _generatedPath;

  static const _reportTypes = [
    'Health Report',
    'Sensor History',
    'Prediction Report',
    'Defect Report',
    'Maintenance Summary',
    'Full Audit Report',
  ];

  @override
  Widget build(BuildContext context) {
    final machinesAsync = ref.watch(machinesStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainer,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: Text('REPORTS',
            style: AppTextStyles.titleLarge.copyWith(letterSpacing: 2)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Report type selector ───────────────────────────────
            _SectionLabel('REPORT TYPE'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _reportTypes.map((t) {
                final sel = t == _selectedType;
                return GestureDetector(
                  onTap: () => setState(() => _selectedType = t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel
                          ? AppColors.primary.withOpacity(0.12)
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: sel ? AppColors.primary : AppColors.outlineVariant,
                        width: sel ? 1.5 : 1,
                      ),
                    ),
                    child: Text(t,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: sel
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          fontWeight: sel
                              ? FontWeight.w700
                              : FontWeight.w400,
                        )),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // ── Machines list (for per-machine reports) ────────────
            _SectionLabel('SELECT MACHINE (OPTIONAL)'),
            const SizedBox(height: 10),
            machinesAsync.when(
              loading: () => const CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.primary),
              error: (_, __) => const SizedBox.shrink(),
              data: (machines) => GlassCard(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    _MachineSelectTile(
                      name: 'All Machines',
                      id: null,
                      selected: widget.machineId == null,
                      onTap: () {},
                    ),
                    ...machines.take(5).map((m) => _MachineSelectTile(
                          name: m.name,
                          id: m.id,
                          selected: widget.machineId == m.id,
                          onTap: () {},
                        )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Generate button ───────────────────────────────────
            CyberButton(
              label: _generating ? 'Generating…' : 'Generate PDF Report',
              icon: Icons.picture_as_pdf_rounded,
              loading: _generating,
              onTap: _generating ? null : _generatePdf,
            ),
            const SizedBox(height: 12),
            CyberButton(
              label: 'Export to Excel',
              icon: Icons.table_chart_outlined,
              outlined: true,
              color: AppColors.secondary,
              onTap: _generating ? null : _exportExcel,
            ),

            // ── Generated file ────────────────────────────────────
            if (_generatedPath != null) ...[
              const SizedBox(height: 20),
              GlassCard(
                borderColor: AppColors.secondary.withOpacity(0.3),
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  const Icon(Icons.check_circle_outline,
                      color: AppColors.secondary, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Report Generated!',
                            style: AppTextStyles.titleMedium
                                .copyWith(color: AppColors.secondary)),
                        Text(
                          _generatedPath!.split('/').last,
                          style: AppTextStyles.monospace
                              .copyWith(fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: _share,
                    icon: const Icon(Icons.share_rounded,
                        color: AppColors.primary),
                  ),
                ]),
              ),
            ],

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Future<void> _generatePdf() async {
    setState(() { _generating = true; _generatedPath = null; });

    try {
      final pdf = pw.Document();

      // Fetch data
      final machines = ref.read(machinesStreamProvider).valueOrNull ?? [];
      final counts = ref.read(machineStatusCountsProvider).valueOrNull ?? {};

      pdf.addPage(
        pw.MultiPage(
          theme: pw.ThemeData.withFont(),
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (ctx) => [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.blueGrey900,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('PredictX',
                          style: pw.TextStyle(
                            color: PdfColors.cyan,
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                          )),
                      pw.Text('AI + AR Predictive Maintenance System',
                          style: pw.TextStyle(color: PdfColors.blueGrey300, fontSize: 10)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(_selectedType,
                          style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold)),
                      pw.Text('Generated: ${DateTime.now().toString().substring(0, 16)}',
                          style: pw.TextStyle(color: PdfColors.blueGrey300, fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // Fleet summary
            pw.Text('Fleet Overview',
                style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.blueGrey200),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
                  children: [
                    _pdfCell('Metric', bold: true),
                    _pdfCell('Count', bold: true),
                  ],
                ),
                pw.TableRow(children: [_pdfCell('Total Machines'), _pdfCell('${counts['total'] ?? machines.length}')]),
                pw.TableRow(children: [_pdfCell('Healthy'), _pdfCell('${counts['healthy'] ?? 0}')]),
                pw.TableRow(children: [_pdfCell('Warning'), _pdfCell('${counts['warning'] ?? 0}')]),
                pw.TableRow(children: [_pdfCell('Critical'), _pdfCell('${counts['critical'] ?? 0}')]),
              ],
            ),
            pw.SizedBox(height: 20),

            // Machine list
            if (machines.isNotEmpty) ...[
              pw.Text('Machine Registry',
                  style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 12),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.blueGrey200),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
                    children: [
                      _pdfCell('Name', bold: true),
                      _pdfCell('Type', bold: true),
                      _pdfCell('Location', bold: true),
                      _pdfCell('Status', bold: true),
                    ],
                  ),
                  ...machines.take(20).map((m) => pw.TableRow(
                    children: [
                      _pdfCell(m.name),
                      _pdfCell(m.type.displayName),
                      _pdfCell(m.location),
                      _pdfCell(m.status.label),
                    ],
                  )),
                ],
              ),
            ],

            pw.SizedBox(height: 20),
            pw.Divider(),
            pw.SizedBox(height: 8),
            pw.Text(
              'Confidential — PredictX System Report — ${DateTime.now().year}',
              style: pw.TextStyle(color: PdfColors.blueGrey400, fontSize: 9),
            ),
          ],
        ),
      );

      final dir  = await getApplicationDocumentsDirectory();
      final file = File(
          '${dir.path}/predictx_${_selectedType.replaceAll(' ', '_').toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());

      setState(() {
        _generatedPath = file.path;
        _generating    = false;
      });
    } catch (e) {
      setState(() => _generating = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate: $e'),
              backgroundColor: AppColors.critical),
        );
      }
    }
  }

  pw.Widget _pdfCell(String text, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: bold ? PdfColors.white : PdfColors.black,
          ),
        ),
      );

  Future<void> _exportExcel() async {
    setState(() => _generating = true);
    try {
      // Using basic CSV as a simple Excel-compatible format
      final machines = ref.read(machinesStreamProvider).valueOrNull ?? [];
      final buffer = StringBuffer();
      buffer.writeln('Name,Type,Location,Status,Installed');
      for (final m in machines) {
        buffer.writeln(
            '${m.name},${m.type.displayName},${m.location},${m.status.label},'
            '${m.installationDate.day}/${m.installationDate.month}/${m.installationDate.year}');
      }

      final dir  = await getApplicationDocumentsDirectory();
      final file = File(
          '${dir.path}/predictx_machines_${DateTime.now().millisecondsSinceEpoch}.csv');
      await file.writeAsString(buffer.toString());
      setState(() { _generatedPath = file.path; _generating = false; });
    } catch (e) {
      setState(() => _generating = false);
    }
  }

  void _share() {
    if (_generatedPath == null) return;
    Share.shareXFiles([XFile(_generatedPath!)],
        text: 'PredictX $_selectedType');
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Row(children: [
        Text(text,
            style: AppTextStyles.bodySmall.copyWith(
                letterSpacing: 2, color: AppColors.textSecondary)),
        const SizedBox(width: 10),
        const Expanded(child: NeonDivider()),
      ]);
}

class _MachineSelectTile extends StatelessWidget {
  final String name;
  final String? id;
  final bool selected;
  final VoidCallback onTap;
  const _MachineSelectTile({required this.name, required this.id,
      required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        dense: true,
        leading: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          color: selected ? AppColors.primary : AppColors.textSecondary,
          size: 18,
        ),
        title: Text(name, style: AppTextStyles.titleMedium.copyWith(fontSize: 13)),
        tileColor: selected ? AppColors.primary.withOpacity(0.06) : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      );
}
