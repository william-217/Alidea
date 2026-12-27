import 'package:material_ui/material_ui.dart';

/// The six media formats tracked by the app.
enum MediaFormat { book, comic, film, series, animation, game }

extension MediaFormatX on MediaFormat {
  String get label => switch (this) {
        MediaFormat.book => 'Books',
        MediaFormat.comic => 'Comics',
        MediaFormat.film => 'Films',
        MediaFormat.series => 'Series',
        MediaFormat.animation => 'Animation',
        MediaFormat.game => 'Games',
      };

  String get singular => switch (this) {
        MediaFormat.book => 'Book',
        MediaFormat.comic => 'Comic',
        MediaFormat.film => 'Film',
        MediaFormat.series => 'Series',
        MediaFormat.animation => 'Animation',
        MediaFormat.game => 'Game',
      };

  IconData get icon => switch (this) {
        MediaFormat.book => Icons.menu_book,
        MediaFormat.comic => Icons.auto_stories,
        MediaFormat.film => Icons.movie,
        MediaFormat.series => Icons.tv,
        MediaFormat.animation => Icons.animation,
        MediaFormat.game => Icons.sports_esports,
      };

  /// Unit used to measure progress.
  String get unitPlural => switch (this) {
        MediaFormat.book => 'pages',
        MediaFormat.comic => 'chapters',
        MediaFormat.film => 'films',
        MediaFormat.series => 'episodes',
        MediaFormat.animation => 'episodes',
        MediaFormat.game => 'hours',
      };

  String get unitSingular => switch (this) {
        MediaFormat.book => 'page',
        MediaFormat.comic => 'chapter',
        MediaFormat.film => 'film',
        MediaFormat.series => 'episode',
        MediaFormat.animation => 'episode',
        MediaFormat.game => 'hour',
      };

  /// Films have nothing to count: they are either watched or not.
  bool get tracksProgress => this != MediaFormat.film;

  /// How much the quick "+" button adds (pages go faster than episodes).
  int get quickStep => this == MediaFormat.book ? 10 : 1;

  String get quickLabel => '+$quickStep ${quickStep == 1 ? unitSingular : unitPlural}';

  String get id => name;

  static MediaFormat fromId(String? id) =>
      MediaFormat.values.firstWhere((f) => f.name == id, orElse: () => MediaFormat.film);
}

enum EntryStatus { planned, inProgress, finished, dropped }

extension EntryStatusX on EntryStatus {
  String get label => switch (this) {
        EntryStatus.planned => 'Plan to start',
        EntryStatus.inProgress => 'In progress',
        EntryStatus.finished => 'Finished',
        EntryStatus.dropped => 'Dropped',
      };

  static EntryStatus fromId(String? id) =>
      EntryStatus.values.firstWhere((s) => s.name == id, orElse: () => EntryStatus.planned);
}

const ratingLabels = ['Bad', 'Poor', 'OK', 'Good', 'Great'];
