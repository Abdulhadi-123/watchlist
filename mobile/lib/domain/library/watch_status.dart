enum WatchStatus {
  watchlist('Watchlist'),
  watching('Watching'),
  completed('Completed'),
  dropped('Dropped');

  const WatchStatus(this.label);

  final String label;
}
