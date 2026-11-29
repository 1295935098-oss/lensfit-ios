import 'package:flutter/material.dart';

import 'models.dart';
import 'repo.dart';

class AppState extends ChangeNotifier {
  final GearRepository repo;
  final GearStore store;
  bool darkMode;

  AppState({required this.repo, required this.store, this.darkMode = false});

  GearData get data => repo.data;

  void setDark(bool v) {
    if (darkMode == v) return;
    darkMode = v;
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    await store.toggleFavorite(id);
    notifyListeners();
  }

  Future<void> toggleMyCamera(String id) async {
    await store.toggleMyCamera(id);
    notifyListeners();
  }

  Future<void> toggleMyLens(String id) async {
    await store.toggleMyLens(id);
    notifyListeners();
  }

  Future<void> toggleMyAccessory(String id) async {
    await store.toggleMyAccessory(id);
    notifyListeners();
  }

  List<Camera> get myCameras =>
      store.myCameras.map((e) => repo.cameraById(e)).whereType<Camera>().toList();

  List<Lens> get myLenses =>
      store.myLenses.map((e) => repo.lensById(e)).whereType<Lens>().toList();

  List<Lens> get favoriteLenses =>
      store.favorites.map((e) => repo.lensById(e)).whereType<Lens>().toList();
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
