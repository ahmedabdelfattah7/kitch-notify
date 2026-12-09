import 'package:flutter_bloc/flutter_bloc.dart';

/// Presentation-only state for the shell: whether the desktop side panel is
/// collapsed to an icon rail. Branch selection belongs to the router.
final class HomeLayoutCubit extends Cubit<bool> {
  HomeLayoutCubit() : super(false);

  void toggleSidebar() => emit(!state);
}
