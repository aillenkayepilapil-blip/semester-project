import 'package:flutter/material.dart';

import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';

/// UI states for the report flow (Activity 9).
enum ReportUiState { idle, loading, success, empty, error, list }

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({super.key});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  static const _categories = [
    'Billing concern',
    'Meter reading issue',
    'Forecast inaccuracy',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _meterController = TextEditingController();
  final _descController = TextEditingController();

  String _category = _categories.first;
  bool _simulateFailure = false; // demo switch: forces one failed submission
  ReportUiState _uiState = ReportUiState.idle;
  final List<_Report> _reports = []; // in-memory only (SIMULATED storage)

  @override
  void dispose() {
    _titleController.dispose();
    _meterController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // ---------- actions ----------

  Future<void> _submitReport() async {
    if (_uiState == ReportUiState.loading) return; // block duplicate submits
    final form = _formKey.currentState; // null when retrying from Error panel
    if (form != null && !form.validate()) return;

    setState(() => _uiState = ReportUiState.loading);
    try {
      await Future<void>.delayed(const Duration(seconds: 3)); // SIMULATED API
      if (_simulateFailure) throw Exception('Simulated failure');
      if (!mounted) return;
      setState(() {
        _reports.insert(
          0,
          _Report(
            ref: 'RPT-${(_reports.length + 1).toString().padLeft(4, '0')}',
            title: _titleController.text.trim(),
            category: _category,
            meter: _meterController.text.trim(),
          ),
        );
        _uiState = ReportUiState.success;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _simulateFailure = false; // fail once so Retry can succeed
        _uiState = ReportUiState.error;
      });
    }
  }

  void _viewReports() => setState(() => _uiState =
      _reports.isEmpty ? ReportUiState.empty : ReportUiState.list);

  void _backToForm() => setState(() => _uiState = ReportUiState.idle);

  void _resetForm() {
    _titleController.clear();
    _meterController.clear();
    _descController.clear();
    setState(() {
      _category = _categories.first;
      _uiState = ReportUiState.idle;
    });
  }

  // ---------- validators ----------

  String? _validateTitle(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Enter a report title';
    if (t.length < 5) return 'Title must be at least 5 characters';
    return null;
  }

  String? _validateMeter(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Enter your meter number';
    if (!RegExp(r'^\d{6,12}$').hasMatch(t)) {
      return 'Meter number must be 6 to 12 digits';
    }
    return null;
  }

  String? _validateDesc(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Describe the concern';
    if (t.length < 10) return 'Description must be at least 10 characters';
    return null;
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Electricity Report')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: _buildBody(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_uiState) {
      case ReportUiState.idle:
      case ReportUiState.loading:
        return _buildForm();
      case ReportUiState.success:
        return _StatePanel(
          icon: Icons.check_circle_outline,
          color: Colors.green,
          title: 'Report submitted',
          message: 'Your report "${_reports.first.title}" was recorded as '
              '${_reports.first.ref}.\n(Simulated response: no database '
              'record was saved.)',
          primaryLabel: 'Submit another report',
          onPrimary: _resetForm,
          secondaryLabel: 'View my reports',
          onSecondary: _viewReports,
        );
      case ReportUiState.empty:
        return _StatePanel(
          icon: Icons.inbox_outlined,
          color: Colors.blueGrey,
          title: 'No reports yet',
          message: 'You have not submitted any electricity reports. '
              'Create your first report to see it here.',
          primaryLabel: 'Create a report',
          onPrimary: _backToForm,
        );
      case ReportUiState.error:
        return _StatePanel(
          icon: Icons.error_outline,
          color: Colors.red,
          title: 'Submission failed',
          message: 'We could not send your report (simulated server error). '
              'Your entries were kept.',
          primaryLabel: 'Retry',
          onPrimary: _submitReport,
          secondaryLabel: 'Edit report',
          onSecondary: _backToForm,
        );
      case ReportUiState.list:
        return _buildList();
    }
  }

  Widget _buildForm() {
    final isLoading = _uiState == ReportUiState.loading;
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Submit a Report', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          const Text('Report a billing, meter, or forecast concern for '
              'your household.'),
          const SizedBox(height: 20),
          IgnorePointer(
            ignoring: isLoading, // fields locked while submitting
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _titleController,
                  label: 'Report title',
                  validator: _validateTitle,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final c in _categories)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _meterController,
                  label: 'Meter number',
                  keyboardType: TextInputType.number,
                  validator: _validateMeter,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _descController,
                  label: 'Description',
                  maxLines: 4,
                  validator: _validateDesc,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Simulate a failed submission (demo only)'),
                  value: _simulateFailure,
                  onChanged: (v) => setState(() => _simulateFailure = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (isLoading) ...[
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                SizedBox(width: 12),
                Text('Submitting your report...'),
              ],
            ),
            const SizedBox(height: 12),
          ],
          AppButton(
            label: isLoading ? 'Submitting...' : 'Submit report',
            onPressed: isLoading ? null : _submitReport, // disabled = no dupes
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: isLoading ? null : _viewReports,
            child: const Text('View my reports'),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('My Reports', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        for (final r in _reports)
          Card(
            child: ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(r.title),
              subtitle: Text('${r.ref}  |  ${r.category}  |  Meter ${r.meter}'),
            ),
          ),
        const SizedBox(height: 8),
        const Text(
          'Reports are kept in memory only (simulated); no database record '
          'is saved.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        AppButton(label: 'New report', onPressed: _resetForm),
      ],
    );
  }
}

class _Report {
  const _Report({
    required this.ref,
    required this.title,
    required this.category,
    required this.meter,
  });
  final String ref;
  final String title;
  final String category;
  final String meter;
}

class _StatePanel extends StatelessWidget {
  const _StatePanel({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(icon, size: 64, color: color),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        AppButton(label: primaryLabel, onPressed: onPrimary),
        if (secondaryLabel != null) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onSecondary,
            child: Text(secondaryLabel!),
          ),
        ],
      ],
    );
  }
}
