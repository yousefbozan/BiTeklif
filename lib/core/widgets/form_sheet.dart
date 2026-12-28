import 'package:flutter/material.dart';

import '../errors/friendly_error.dart';

/// One text input of a [showFormSheet] form.
class SheetField {
  const SheetField({
    required this.key,
    required this.label,
    this.initial = '',
    this.hint,
    this.keyboard,
    this.maxLines = 1,
    this.maxLength,
    this.validate,
  });

  final String key;
  final String label;
  final String initial;
  final String? hint;
  final TextInputType? keyboard;
  final int maxLines;
  final int? maxLength;

  /// Returns the problem in Turkish, or null when the value is acceptable.
  final String? Function(String value)? validate;
}

String? requiredText(String value) =>
    value.trim().isEmpty ? 'Bu alan zorunludur.' : null;

/// Bottom-sheet form that stays open, with its input, until [onSubmit]
/// succeeds. Resolves to true after a successful submit.
Future<bool> showFormSheet(
  BuildContext context, {
  required String title,
  String? description,
  required List<SheetField> fields,
  required String submitLabel,
  String? confirmation,
  required Future<void> Function(Map<String, String> values) onSubmit,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormSheet(
        title: title,
        description: description,
        fields: fields,
        submitLabel: submitLabel,
        confirmation: confirmation,
        onSubmit: onSubmit,
      ),
    ) ??
    false;

class _FormSheet extends StatefulWidget {
  const _FormSheet({
    required this.title,
    required this.description,
    required this.fields,
    required this.submitLabel,
    required this.confirmation,
    required this.onSubmit,
  });

  final String title;
  final String? description;
  final List<SheetField> fields;
  final String submitLabel;

  /// A statement that has to be ticked before submitting.
  final String? confirmation;
  final Future<void> Function(Map<String, String> values) onSubmit;

  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  final _form = GlobalKey<FormState>();
  late final _controllers = {
    for (final field in widget.fields)
      field.key: TextEditingController(text: field.initial)
  };
  bool _confirmed = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSubmit({
        for (final entry in _controllers.entries)
          entry.key: entry.value.text.trim()
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = friendlyError(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              if (widget.description != null) ...[
                const SizedBox(height: 6),
                Text(widget.description!),
              ],
              for (final field in widget.fields) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _controllers[field.key],
                  keyboardType: field.maxLines > 1
                      ? TextInputType.multiline
                      : field.keyboard,
                  maxLines: field.maxLines,
                  maxLength: field.maxLength,
                  decoration: InputDecoration(
                    labelText: field.label,
                    hintText: field.hint,
                    alignLabelWithHint: field.maxLines > 1,
                  ),
                  validator: (value) => field.validate?.call(value ?? ''),
                ),
              ],
              if (widget.confirmation != null)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _confirmed,
                  onChanged: (value) =>
                      setState(() => _confirmed = value ?? false),
                  title: Text(widget.confirmation!),
                ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!,
                    style: const TextStyle(color: Color(0xFFDC2626))),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _saving ||
                        (widget.confirmation != null && !_confirmed)
                    ? null
                    : _submit,
                child: Text(_saving ? 'Kaydediliyor…' : widget.submitLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
