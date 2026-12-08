import 'package:latlong2/latlong.dart';

import '../utils/geo.dart';

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.categoryKey,
    required this.categoryValue,
    required this.latitude,
    required this.longitude,
  });

  static const categoryKeys = [
    'tourism', 'historic', 'amenity', 'shop', 'leisure', 'office',
    'healthcare', 'craft', 'sport', 'emergency', 'public_transport',
    'railway', 'aeroway', 'highway', 'man_made', 'natural', 'waterway',
    'building', 'landuse',
  ];

  static const unknownKey = 'ine';

  static Place? fromOverpass(Map<String, dynamic> element) {
    final tags = (element['tags'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final name = tags['name'];
    if (name is! String || name.trim().isEmpty) return null;
    if (isExcluded(tags)) return null;

    final center = element['center'] as Map?;
    final lat = (element['lat'] ?? center?['lat']) as num?;
    final lon = (element['lon'] ?? center?['lon']) as num?;
    if (lat == null || lon == null) return null;

    var key = unknownKey;
    var value = '';
    for (final candidate in categoryKeys) {
      final tagValue = tags[candidate];
      if (tagValue is String) {
        key = candidate;
        value = tagValue;
        break;
      }
    }

    return Place(
      id: '${element['type']}/${element['id']}',
      name: name.trim(),
      categoryKey: key,
      categoryValue: value,
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
    );
  }

  static final _allowedHighway =
      RegExp(r'^(bus_stop|platform|rest_area|services|trailhead)$');
  static final _excludedType = RegExp(
    r'^(route|route_master|superroute|network|boundary|associatedStreet'
    r'|street|waterway|public_transport)$',
  );
  static final _excludedWaterway =
      RegExp(r'^(river|stream|canal|ditch|drain|riverbank)$');
  static final _excludedRailway =
      RegExp(r'^(rail|tram|light_rail|subway|narrow_gauge|abandoned|disused)$');
  static final _excludedPower = RegExp(r'^(line|minor_line|cable)$');

  static bool isExcluded(Map<String, dynamic> tags) {
    String tag(String key) {
      final value = tags[key];
      return value is String ? value : '';
    }

    final highway = tag('highway');
    return (highway.isNotEmpty && !_allowedHighway.hasMatch(highway)) ||
        tag('place').isNotEmpty ||
        tag('boundary').isNotEmpty ||
        tag('route').isNotEmpty ||
        _excludedType.hasMatch(tag('type')) ||
        tag('landuse') == 'residential' ||
        _excludedWaterway.hasMatch(tag('waterway')) ||
        tag('water') == 'river' ||
        _excludedRailway.hasMatch(tag('railway')) ||
        _excludedPower.hasMatch(tag('power'));
  }

  factory Place.fromJson(Map<String, dynamic> json) {
    return Place(
      id: json['id'] as String,
      name: json['nazov'] as String,
      categoryKey: json['kluc'] as String,
      categoryValue: json['hodnota'] as String,
      latitude: (json['lat'] as num).toDouble(),
      longitude: (json['lon'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nazov': name,
        'kluc': categoryKey,
        'hodnota': categoryValue,
        'lat': latitude,
        'lon': longitude,
      };

  final String id;
  final String name;

  final String categoryKey;
  final String categoryValue;
  final double latitude;
  final double longitude;

  LatLng get latLng => LatLng(latitude, longitude);

  String get categoryLabel =>
      _labels['$categoryKey=$categoryValue'] ??
      _defaultLabels[categoryKey] ??
      'Miesto';

  static const _labels = {
    'amenity=restaurant': 'Reštaurácia',
    'amenity=cafe': 'Kaviareň',
    'amenity=bar': 'Bar',
    'amenity=pub': 'Krčma',
    'amenity=fast_food': 'Rýchle občerstvenie',
    'amenity=ice_cream': 'Zmrzlina',
    'amenity=pharmacy': 'Lekáreň',
    'amenity=bank': 'Banka',
    'amenity=library': 'Knižnica',
    'amenity=theatre': 'Divadlo',
    'amenity=cinema': 'Kino',
    'amenity=arts_centre': 'Kultúrne centrum',
    'amenity=place_of_worship': 'Sakrálna stavba',
    'amenity=school': 'Škola',
    'amenity=university': 'Univerzita',
    'amenity=hospital': 'Nemocnica',
    'amenity=fuel': 'Čerpacia stanica',
    'amenity=post_office': 'Pošta',
    'amenity=parking': 'Parkovisko',
    'amenity=kindergarten': 'Materská škola',
    'amenity=college': 'Škola',
    'amenity=clinic': 'Poliklinika',
    'amenity=doctors': 'Ambulancia',
    'amenity=dentist': 'Zubár',
    'amenity=veterinary': 'Veterinár',
    'amenity=police': 'Polícia',
    'amenity=fire_station': 'Hasiči',
    'amenity=townhall': 'Mestský úrad',
    'amenity=courthouse': 'Súd',
    'amenity=marketplace': 'Trhovisko',
    'amenity=bus_station': 'Autobusová stanica',
    'amenity=car_wash': 'Autoumyváreň',
    'amenity=community_centre': 'Komunitné centrum',
    'amenity=nightclub': 'Nočný klub',
    'amenity=fountain': 'Fontána',
    'tourism=museum': 'Múzeum',
    'tourism=gallery': 'Galéria',
    'tourism=attraction': 'Atrakcia',
    'tourism=viewpoint': 'Vyhliadka',
    'tourism=artwork': 'Umelecké dielo',
    'tourism=hotel': 'Hotel',
    'tourism=guest_house': 'Penzión',
    'tourism=hostel': 'Hostel',
    'tourism=apartment': 'Apartmán',
    'tourism=camp_site': 'Kemping',
    'tourism=zoo': 'Zoo',
    'tourism=information': 'Informácie',
    'historic=castle': 'Hrad',
    'historic=monument': 'Pamätník',
    'historic=memorial': 'Pamätník',
    'leisure=park': 'Park',
    'leisure=garden': 'Záhrada',
    'leisure=playground': 'Detské ihrisko',
    'leisure=pitch': 'Ihrisko',
    'leisure=stadium': 'Štadión',
    'leisure=swimming_pool': 'Bazén',
    'leisure=sports_centre': 'Športové centrum',
    'leisure=fitness_centre': 'Fitnes',
    'leisure=nature_reserve': 'Prírodná rezervácia',
    'shop=supermarket': 'Supermarket',
    'shop=convenience': 'Potraviny',
    'shop=bakery': 'Pekáreň',
    'shop=butcher': 'Mäsiarstvo',
    'shop=mall': 'Nákupné centrum',
    'shop=clothes': 'Oblečenie',
    'shop=shoes': 'Obuv',
    'shop=hairdresser': 'Kaderníctvo',
    'shop=florist': 'Kvetinárstvo',
    'shop=books': 'Kníhkupectvo',
    'shop=electronics': 'Elektronika',
    'shop=car_repair': 'Autoservis',
    'office=government': 'Úrad',
    'office=company': 'Firma',
    'healthcare=hospital': 'Nemocnica',
    'healthcare=pharmacy': 'Lekáreň',
    'healthcare=doctor': 'Ambulancia',
    'healthcare=dentist': 'Zubár',
    'public_transport=platform': 'Zastávka',
    'public_transport=stop_position': 'Zastávka',
    'public_transport=station': 'Stanica',
    'highway=bus_stop': 'Autobusová zastávka',
    'railway=station': 'Železničná stanica',
    'railway=halt': 'Železničná zastávka',
    'railway=tram_stop': 'Električková zastávka',
    'man_made=tower': 'Veža',
    'man_made=water_tower': 'Vodojem',
    'man_made=bridge': 'Most',
    'natural=peak': 'Vrch',
    'natural=water': 'Vodná plocha',
    'natural=wood': 'Les',
    'natural=tree': 'Strom',
    'natural=spring': 'Prameň',
    'building=church': 'Kostol',
    'building=school': 'Škola',
    'building=university': 'Univerzita',
  };

  static const _defaultLabels = {
    'tourism': 'Turistické miesto',
    'historic': 'Pamiatka',
    'amenity': 'Služby',
    'shop': 'Obchod',
    'leisure': 'Voľný čas',
    'office': 'Kancelária / firma',
    'healthcare': 'Zdravotníctvo',
    'craft': 'Remeslo / dielňa',
    'sport': 'Šport',
    'emergency': 'Záchranná služba',
    'public_transport': 'Zastávka',
    'railway': 'Železnica',
    'aeroway': 'Letisko',
    'highway': 'Doprava',
    'man_made': 'Stavba',
    'natural': 'Príroda',
    'waterway': 'Vodný tok',
    'building': 'Budova',
    'landuse': 'Oblasť',
  };
}

class NearbyPlace {
  const NearbyPlace({required this.place, required this.distance});

  final Place place;

  final double distance;

  static List<NearbyPlace> nearest(
    Iterable<Place> places,
    LatLng from, {
    int count = 10,
  }) {
    final sorted = [
      for (final place in places)
        NearbyPlace(
          place: place,
          distance: distanceInMeters(
            from.latitude,
            from.longitude,
            place.latitude,
            place.longitude,
          ),
        ),
    ]..sort((a, b) => a.distance.compareTo(b.distance));

    final seenNames = <String>{};
    final result = <NearbyPlace>[];
    for (final item in sorted) {
      if (!seenNames.add(item.place.name.toLowerCase())) continue;
      result.add(item);
      if (result.length == count) break;
    }
    return result;
  }
}
