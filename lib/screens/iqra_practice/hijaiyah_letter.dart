/// Data model + static list for the 28 Hijaiyah letters used in the
/// IQRO' PRACTICE flashcard screen.
///
/// Asset path assumptions (adjust here if your file names differ):
///   - Letter images : assets/images/letter_1.png ... letter_28.png
///   - Letter sounds : assets/audio/letter_1.mp3 ... letter_28.mp3
///   - Background    : assets/images/forest_background.png
///
/// Both folders must be declared under `flutter: assets:` in pubspec.yaml.
class HijaiyahLetter {
  final int number; // 1-28
  final String name; // transliteration shown under the image (e.g. "khaa")
  final String imageAsset;
  final String audioAsset;

  const HijaiyahLetter({
    required this.number,
    required this.name,
    required this.imageAsset,
    required this.audioAsset,
  });
}

// List of Hijaiyah letter names in order (1-28)
const List<String> hijaiyahNames = [
  'alif', 'baa', 'taa', 'tsaa', 'jiim', 'haa', 'khaa',
  'daal', 'dzaal', 'raa', 'zaa', 'siin', 'syiin', 'shaad',
  'dhaad', 'thaa', 'zhaa', 'ain', 'ghain', 'faa',
  'qaaf', 'kaaf', 'laam', 'miim', 'nuun', 'waawu',
  'haa', 'hamzah'
];

final List<HijaiyahLetter> hijaiyahLetters = List.generate(28, (index) {
  final number = index + 1;
  return HijaiyahLetter(
    number: number,
    name: hijaiyahNames[index], // Added the required name parameter
    imageAsset: 'assets/images/letter_$number.png',
    audioAsset: 'assets/audio/letter_$number.mp3',
  );
});