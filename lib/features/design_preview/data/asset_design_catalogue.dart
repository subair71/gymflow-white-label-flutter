import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/design_screen.dart';

class AssetDesignCatalogue implements DesignCatalogue {
  final AssetBundle bundle;
  AssetDesignCatalogue(this.bundle);
  @override
  Future<List<DesignScreen>> load() async {
    final data =
        jsonDecode(await bundle.loadString('assets/fitness/screens.json'))
            as List;
    return data.map((row) => DesignScreen.fromJson(row)).toList();
  }
}

final designCatalogueProvider =
    Provider<DesignCatalogue>((ref) => AssetDesignCatalogue(rootBundle));
final designScreensProvider =
    FutureProvider((ref) => ref.watch(designCatalogueProvider).load());
