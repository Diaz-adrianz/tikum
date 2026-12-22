enum FeedSort {
  distance('distance'),
  time('time'),
  guests('guests');

  const FeedSort(this.wire);

  final String wire;
}
