import 'package:flutter/material.dart';

import 'pet_view_model.dart';

/// UI-01: Layar penamaan peliharaan pertama kali saat aplikasi baru dibuka.
/// NFR-ARS-02: View hanya mengenal tepat satu ViewModel ([PetViewModel]).
class FirstNameScreen extends StatefulWidget {
  const FirstNameScreen({
    super.key,
    required this.viewModel,
    this.onCompleted,
  });

  final PetViewModel viewModel;
  final VoidCallback? onCompleted;

  @override
  State<FirstNameScreen> createState() => _FirstNameScreenState();
}

class _FirstNameScreenState extends State<FirstNameScreen> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final result = await widget.viewModel.adopt(_nameController.text);
    if (!mounted) return;

    if (!result.isSuccess) {
      final msg = result.message;
      if (msg != null && msg.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
      return;
    }

    widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PiaraKu'),
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.pets, size: 72),
                    const SizedBox(height: 16),
                    Text(
                      'Selamat datang di PiaraKu!',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Beri nama peliharaan pertamamu (1–12 karakter).',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _nameController,
                      maxLength: 12,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Nama Peliharaan',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: widget.viewModel.isBusy ? null : _submit,
                      child: const Text('Mulai Merawat'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
