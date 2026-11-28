# Nancy's Hair ✂️🎀

A playful hair salon game for kids, for **iPhone and Android**. Pick a client, then snip, grow, brush, wash, dry, curl and color their hair with real salon tools — and finish the look with accessories and a photo.

Built with [Flutter](https://flutter.dev). Every character, tool and sound effect is drawn or generated in code.

## Features

- **Six clients** — Nancy, Ollie, Mei, Kiki, Bo and Leo — each with their own hair, skin, eyes and style.
- **Strand-by-strand hair** that you can really change:
  - ✂️ **Scissors** cut wherever you swipe, and the cut hair falls away
  - 🧪 **Grow potion** makes hair longer
  - 🪮 **Comb** moves and smooths hair; the **brush** moves it but keeps curls and volume
  - 💦 **Spray bottle** and 🧴 **shampoo** (with foamy suds) make hair wet and drippy
  - 💨 **Dryer** dries hair and makes it fluffy
  - 🌀 **Curling wand** and **straightener**
  - 🎨 **Dye brush** with 12 colors plus rainbow
- **Expressive faces** — clients react to everything you do: startled when you snip, blissful when you comb, scrunched up when you spray water, worried if you cut it all off.
- **Style mode** — shirts and 22 accessories to drag, pinch and twist into place.
- **Photo booth** — save or share a picture of the finished look.
- **Sound effects** for every tool, generated from scratch (see `tool/gen_sounds.dart`).

## Running it

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install), plus Xcode (for iPhone) and/or Android Studio (for Android).

```bash
flutter pub get
flutter run            # pick an iPhone simulator, Android emulator or device
```

Run the tests:

```bash
flutter test
```

Regenerate the sound effects (they're already included in `assets/sounds`):

```bash
dart run tool/gen_sounds.dart
```

## Project layout

| Path | What's in it |
|---|---|
| `lib/hair_engine.dart` | Hair strands, gravity, and what each tool does to the hair |
| `lib/painter.dart` | Drawing the clients: hair, faces, expressions, salon scenery, effects |
| `lib/tool_art.dart` | The drawn salon tools and the tool counter |
| `lib/session.dart` | What happens while a client is in the chair (tools, reactions, suds) |
| `lib/screens/` | Title screen, client picker, salon |
| `test/` | Tests, including hundreds of random comb and brush sessions |
| `tool/gen_sounds.dart` | Generates all the sound effects |

## License

Copyright © 2026 DieynabouD. **All rights reserved** — see [LICENSE](LICENSE).
You're welcome to read the code and run the game for yourself, but please don't copy, reuse or republish the game, its characters or its art without permission.

The [Fredoka](https://github.com/hafontia/Fredoka-One) font is included under the SIL Open Font License (see `assets/fonts/OFL.txt`).
