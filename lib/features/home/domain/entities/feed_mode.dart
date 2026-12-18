enum FeedMode {
  general,
  following;

  String get label =>
      this == FeedMode.general ? 'General' : 'Following';

  String get apiKey =>
      this == FeedMode.general ? 'general' : 'following';
}
