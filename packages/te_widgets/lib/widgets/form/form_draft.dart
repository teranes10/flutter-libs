import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:te_widgets/te_widgets.dart';

/// Keeps the unsaved values of a form with [TFormBase.persistDraft] in local storage while it is open.
///
/// The stored draft is restored before [builder] first runs, so the fields are built with its values, and the section
/// (tab/step) the user was on is opened again. Call `clearDraft` once the form is saved or cancelled; closing it any other way
/// (close button, click outside, page refresh) keeps the draft. For a form without [TFormBase.persistDraft] this only calls [builder].
///
/// [TFormService] and the CRUD table inline form use it already.
class TFormDraftScope extends StatefulWidget {
  final TFormBase form;
  final TFormController controller;
  final Widget Function(BuildContext context, Future<void> Function() clearDraft) builder;

  const TFormDraftScope({super.key, required this.form, required this.controller, required this.builder});

  @override
  State<TFormDraftScope> createState() => _TFormDraftScopeState();
}

class _TFormDraftScopeState extends State<TFormDraftScope> {
  String? _key;
  SharedPreferences? _prefs;
  Timer? _timer;

  /// What is stored, or (with nothing stored) the untouched form: a write happens only when the form differs from it.
  String? _last;
  bool _ready = false;
  bool _cleared = false;

  @override
  void initState() {
    super.initState();
    final form = widget.form;
    if (form.persistDraft) {
      assert(form.draftKey != null, '${form.runtimeType}: persistDraft needs a draftKey (or storageKey)');
      if (form.draftKey != null) _key = 'te_form_draft:${form.draftKey}';
    }
    if (_key == null) {
      _ready = true;
    } else {
      _open();
    }
  }

  String _values() => jsonEncode(widget.form.toDraft());
  String _snapshot(String values) => '${widget.controller.index}|$values';

  Future<void> _open() async {
    int section = 0;
    var restored = false;
    try {
      final prefs = _prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final stored = prefs.getString(_key!);
      if (stored != null) {
        final split = stored.indexOf('|');
        section = int.parse(stored.substring(0, split));
        widget.form.restoreDraft(jsonDecode(stored.substring(split + 1)) as Map<String, dynamic>);
        restored = true;
      }
    } catch (e) {
      // unreadable or from an older shape of the form: drop it and start clean
      debugPrint('TFormDraftScope: could not restore $_key: $e');
      section = 0;
      unawaited(_prefs?.remove(_key!));
    }
    if (!mounted) return;
    setState(() => _ready = true);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (restored && section > 0) await widget.controller.goTo(section);
      if (!mounted || _cleared) return;
      _last = _snapshot(_values());
      // ponytail: polled, because props can change without notifying (nested forms, custom fields); hook change events if it ever shows up in a profile
      _timer = Timer.periodic(const Duration(milliseconds: 500), (_) => _write());
    });
  }

  void _write() {
    if (_cleared || _last == null) return;
    try {
      final next = _snapshot(_values());
      if (next == _last) return;
      _last = next;
      unawaited(_prefs!.setString(_key!, next));
    } catch (e) {
      debugPrint('TFormDraftScope: could not save $_key: $e');
    }
  }

  Future<void> _clear() async {
    _cleared = true;
    _timer?.cancel();
    if (_key != null) await _prefs?.remove(_key!);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _write();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ready ? widget.builder(context, _clear) : const SizedBox.shrink();
}
