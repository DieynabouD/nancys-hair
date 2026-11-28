import 'package:material_ui/material_ui.dart';

import '../candy.dart';
import '../character.dart';
import '../models.dart';
import '../painter.dart';
import '../theme.dart';

class PickerScreen extends StatelessWidget {
  final GameStore store;
  final void Function(String id) onPick;
  final VoidCallback onHome;
  const PickerScreen({super.key, required this.store, required this.onPick, required this.onHome});

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      const SalonBackground(),
      SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
            child: Row(children: [
              RoundButton(icon: Icons.home_rounded, tint: Candy.sky, onTap: onHome),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text("Who's in the chair?", style: bubbly(28)),
                ),
              ),
            ]),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.76,
              ),
              itemCount: Client.all.length,
              itemBuilder: (context, i) {
                final c = Client.all[i];
                return ClientCard(look: store.looks[c.id]!, index: i, onTap: () => onPick(c.id));
              },
            ),
          ),
        ]),
      ),
    ]);
  }
}

class ClientCard extends StatefulWidget {
  final ClientLook look;
  final int index;
  final VoidCallback onTap;
  const ClientCard({super.key, required this.look, required this.index, required this.onTap});

  @override
  State<ClientCard> createState() => _ClientCardState();
}

class _ClientCardState extends State<ClientCard> {
  bool _shown = false;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 60 * widget.index), () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final client = widget.look.client;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: () {
        Haptics.pop();
        widget.onTap();
      },
      child: AnimatedOpacity(
        opacity: _shown ? 1 : 0,
        duration: const Duration(milliseconds: 300),
        child: AnimatedScale(
          scale: !_shown ? 0.5 : (_pressed ? 0.94 : 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.elasticOut,
          child: Container(
            decoration: BoxDecoration(
              color: client.card.color,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white, width: 5),
              boxShadow: [BoxShadow(color: black(0.15), blurRadius: 8, offset: const Offset(0, 5))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: Column(children: [
                Expanded(child: CharacterArt(look: widget.look)),
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(client.name, textAlign: TextAlign.center, style: bubbly(22)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
