import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'screens/picker_screen.dart';
import 'screens/salon_screen.dart';
import 'screens/title_screen.dart';
import 'sound.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SoundFX.shared.warmUp();
  runApp(const NancysHairApp());
}

class NancysHairApp extends StatelessWidget {
  const NancysHairApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Nancy's Hair",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Fredoka'),
      home: const RootView(),
    );
  }
}

sealed class Screen {
  const Screen();
}

class TitleScreenState extends Screen {
  const TitleScreenState();
}

class PickerScreenState extends Screen {
  const PickerScreenState();
}

class SalonScreenState extends Screen {
  final String id;
  const SalonScreenState(this.id);
}

class RootView extends StatefulWidget {
  const RootView({super.key});

  @override
  State<RootView> createState() => _RootViewState();
}

class _RootViewState extends State<RootView> {
  final store = GameStore();
  Screen screen = const TitleScreenState();
  bool switching = false;

  void go(Screen s) {
    if (switching) return;
    setState(() {
      switching = true;
      screen = s;
    });
    // The screen sliding away must not catch taps meant for the new one.
    Future.delayed(const Duration(milliseconds: 550), () {
      if (mounted) setState(() => switching = false);
    });
  }

  Widget _current() {
    return switch (screen) {
      TitleScreenState() => TitleScreen(key: const ValueKey('title'), store: store, onPlay: () => go(const PickerScreenState())),
      PickerScreenState() => PickerScreen(
          key: const ValueKey('picker'),
          store: store,
          onPick: (id) => go(SalonScreenState(id)),
          onHome: () => go(const TitleScreenState()),
        ),
      SalonScreenState(:final id) => SalonScreen(
          key: ValueKey('salon-$id'),
          look: store.looks[id]!,
          onBack: () => go(const PickerScreenState()),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IgnorePointer(
        ignoring: switching,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) {
            final fromRight = (child.key as ValueKey).value.toString().startsWith('salon');
            return FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(begin: Offset(fromRight ? 0.25 : -0.25, 0), end: Offset.zero).animate(anim),
                child: child,
              ),
            );
          },
          child: _current(),
        ),
      ),
    );
  }
}
