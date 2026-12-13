import '../../domain/title/media_title.dart';

// Mapping lives in the data layer: the wire format (SHOW, 2008-01-20) is translated into domain types here and
// nowhere else. Shared by the title, library and discover repositories.

MediaTitle titleFromJson(Map<String, dynamic> json, {String idKey = 'id'}) => MediaTitle(
      id: json[idKey] as int,
      kind: titleKindFromJson(json['kind']),
      name: json['name'] as String,
      overview: json['overview'] as String?,
      releaseDate: parseDate(json['releaseDate']),
      posterUrl: json['posterUrl'] as String?,
    );

TitleKind titleKindFromJson(Object? value) => value == 'MOVIE' ? TitleKind.movie : TitleKind.show;

String titleKindToJson(TitleKind kind) => kind == TitleKind.movie ? 'MOVIE' : 'SHOW';

DateTime? parseDate(Object? value) => value == null ? null : DateTime.parse(value as String);
