// SNAPSHOT COMMIT 40 — Introduction to Bloc (25:37:43)
// Salin ke: lib/bloc/counter_bloc.dart
//
// Contoh Bloc paling sederhana untuk memahami pola Event -> Bloc -> State.
// State-nya cukup sebuah int. Ini murni bahan belajar; diganti AuthBloc
// sungguhan di commit 41. Untuk mencobanya, buat CounterView kecil yang
// membungkus BlocProvider(create: (_) => CounterBloc()) + BlocBuilder.

import 'package:flutter_bloc/flutter_bloc.dart';

// ---- Event ----
abstract class CounterEvent {
  final int amount;
  const CounterEvent(this.amount);
}

class IncrementEvent extends CounterEvent {
  const IncrementEvent(super.amount);
}

class DecrementEvent extends CounterEvent {
  const DecrementEvent(super.amount);
}

// ---- Bloc ----
// Bloc<Event, State>. Di sini State = int.
class CounterBloc extends Bloc<CounterEvent, int> {
  CounterBloc() : super(0) {
    on<IncrementEvent>((event, emit) => emit(state + event.amount));
    on<DecrementEvent>((event, emit) => emit(state - event.amount));
  }
}
