import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'empty_state.dart';
import 'skeleton_loader.dart';

/// Pembungkus standar untuk AsyncValue: setiap layar selalu punya
/// state loading / error / data yang jelas.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.builder,
    this.loading,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final Widget? loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: builder,
      loading: () => loading ?? const ListSkeleton(),
      error: (error, _) => EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Gagal memuat data',
        message: 'Periksa koneksi lalu coba lagi.\n($error)',
        isError: true,
        actionLabel: onRetry != null ? 'Coba lagi' : null,
        onAction: onRetry,
      ),
    );
  }
}
