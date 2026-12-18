import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'dart:io';

import '../app_controller.dart';

class VisitForm extends ConsumerStatefulWidget {
  const VisitForm({super.key});
  @override
  ConsumerState<VisitForm> createState() => _VisitFormState();
}

class _VisitFormState extends ConsumerState<VisitForm> {
  final _form = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _note = TextEditingController();
  String? _outcome;
  XFile? _photo;
  bool _saving = false;
  bool _picking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _photo = ref.read(photosProvider).recovered;
  }

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final photo = await ref
          .read(photosProvider)
          .picker
          .pickImage(
            source: source,
            maxWidth: 1600,
            maxHeight: 1600,
            imageQuality: 80,
            requestFullMetadata: false,
          );
      if (mounted && photo != null) setState(() => _photo = photo);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not open photos. Check permissions or try the gallery.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_photo == null) {
      setState(() => _error = 'Add a shop-front photo to continue.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(appProvider.notifier)
          .save(
            shop: _shop.text.trim(),
            outcome: _outcome!,
            note: _note.text.trim(),
            photo: _photo!,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save on this phone. Check free storage and try again. Your form is still here.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(title: const Text('Log a visit')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'A stop worth remembering.',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text('Save now. Sync when the service is available.'),
                const SizedBox(height: 24),
                TextFormField(
                  key: const Key('shopName'),
                  controller: _shop,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Shop name',
                    hintText: 'e.g. Corner Market',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Enter the shop name.'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const Key('outcome'),
                  initialValue: _outcome,
                  decoration: const InputDecoration(labelText: 'Visit outcome'),
                  items:
                      const ['Order taken', 'Follow-up needed', 'Shop closed']
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                  onChanged: _saving
                      ? null
                      : (v) => setState(() => _outcome = v),
                  validator: (v) => v == null ? 'Choose an outcome.' : null,
                ),
                const SizedBox(height: 24),
                const Text(
                  'SHOP-FRONT PHOTO',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                if (_photo != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      File(_photo!.path),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 80,
                        child: Center(
                          child: Text('Please select this photo again.'),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 116,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8ECE4),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined, size: 30),
                        SizedBox(height: 8),
                        Text('One photo, a little more context.'),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saving || _picking
                            ? null
                            : () => _pick(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Camera'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('gallery'),
                        onPressed: _saving || _picking
                            ? null
                            : () => _pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('note'),
                  controller: _note,
                  enabled: !_saving,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 500,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    hintText: 'Anything to remember for next time?',
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('saveVisit'),
                  onPressed: _saving || _picking ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(_saving ? 'Saving on phone…' : 'Save visit'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your visit and photo are saved on this phone first.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
