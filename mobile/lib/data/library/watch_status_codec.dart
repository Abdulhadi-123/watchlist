import '../../domain/library/watch_status.dart';

/// Wire format of [WatchStatus]: the backend's enum names (WATCHLIST, WATCHING, ...).
WatchStatus? watchStatusFromJson(Object? value) =>
    value == null ? null : WatchStatus.values.byName((value as String).toLowerCase());

String watchStatusToJson(WatchStatus status) => status.name.toUpperCase();
