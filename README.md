# Mini Games

96 free mini games in one app, built with Flutter and Flame.

**Play in your browser:** https://izzahazmi-114.github.io/minigame/

![Home screen](docs/portfolio-screenshots/1-home-games.png)

## What's inside

- **Games**: arcade, puzzle and word games, board and card classics (Chess, Sudoku, Reversi, Big Two) and brain puzzles.
- **Permainan Malaysia**: kampung favourites such as Congkak, Gasing, Baling Selipar, Teh Tarik and Jalan Sesak.
- **Mystery Stories**: spooky detective cases told through scenes and puzzles.
- **Cooking Stories**: cosy recipes from Nenek's kitchen.
- **Play Together**: pass-the-phone party games (Werewolf, Mafia, Imposter Word and more) and face-to-face two-player games.

Search, favourites, recently played games and best scores are all saved on your device. There's no account and nothing is uploaded.

## Run it locally

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install).

```bash
flutter pub get
flutter run -d chrome        # or pick a phone or emulator
flutter test                 # run the tests
```

## Deploying

Every push to `main` builds the web version and publishes it to GitHub Pages
(see [.github/workflows/deploy.yml](.github/workflows/deploy.yml)).

To build it yourself:

```bash
flutter build web --release --base-href /minigame/
```

The site is then in `build/web`.
