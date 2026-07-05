import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/image_compressor.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/task_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_image.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/section_header.dart';

/// Ajukan kendala: jenis (material/akses/cuaca/lainnya) + catatan + foto.
/// Status tugas menjadi `blocked` dan admin mendapat notifikasi.
class EscalationScreen extends ConsumerStatefulWidget {
  const EscalationScreen({super.key, required this.taskId});

  final String taskId;

  @override
  ConsumerState<EscalationScreen> createState() => _EscalationScreenState();
}

class _EscalationScreenState extends ConsumerState<EscalationScreen> {
  EscalationType _type = EscalationType.material;
  final _notesController = TextEditingController();
  String? _imagePath;
  bool _submitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await ImageCompressor.pick(ImageSource.camera);
    if (file != null) setState(() => _imagePath = file.path);
  }

  Future<void> _submit() async {
    if (_notesController.text.trim().length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jelaskan kendalanya (minimal 10 karakter).'),
        ),
      );
      return;
    }

    final task = ref.read(taskDetailProvider(widget.taskId)).valueOrNull;
    if (task == null) return;

    setState(() => _submitting = true);
    try {
      await ref
          .read(taskRepositoryProvider)
          .submitEscalation(
            task: task,
            type: _type,
            description: _notesController.text.trim(),
            imagePath: _imagePath,
          );
      ref.invalidate(taskEscalationsProvider(widget.taskId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kendala terkirim. Admin dinas sudah diberi tahu.'),
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengirim: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskAsync = ref.watch(taskDetailProvider(widget.taskId));

    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Kendala')),
      body: taskAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal memuat tugas',
          message: '$e',
          isError: true,
        ),
        data: (task) {
          if (task == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Tugas tidak ditemukan',
              message: 'Tugas mungkin sudah ditutup.',
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    Text(
                      task.report?.title ?? 'Tugas',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Pengerjaan akan ditandai terkendala sampai kamu melanjutkannya kembali.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const SectionHeader(title: 'Jenis kendala'),
                    const SizedBox(height: 10),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.6,
                      children: [
                        for (final type in EscalationType.values)
                          InkWell(
                            onTap: () => setState(() => _type = type),
                            borderRadius: BorderRadius.circular(13),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: _type == type
                                    ? AppColors.dangerLight
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: _type == type
                                      ? AppColors.danger
                                      : AppColors.softBorder,
                                  width: _type == type ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    type.icon,
                                    size: 18,
                                    color: _type == type
                                        ? AppColors.danger
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      type.label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: _type == type
                                            ? const Color(0xFFB93A39)
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _notesController,
                      maxLines: 4,
                      maxLength: 300,
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Catatan kendala',
                        hintText:
                            'Contoh: Material aspal habis, menunggu kiriman besok pagi.',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const SectionHeader(title: 'Foto pendukung (opsional)'),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: _pickImage,
                      child: _imagePath == null
                          ? Container(
                              height: 120,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    color: AppColors.textSecondary,
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Tambah foto kondisi lapangan',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : AppImage(
                              source: _imagePath!,
                              height: 150,
                              width: double.infinity,
                              // Ketuk = ganti foto (GestureDetector di luar).
                              tappable: false,
                            ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: PrimaryButton(
                    label: 'Kirim kendala',
                    color: AppColors.danger,
                    loading: _submitting,
                    onPressed: _submit,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
