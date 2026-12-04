import 'dart:collection';
import 'package:flutter/services.dart';

/// On-demand bounded LRU cache for large bundled assets (Markdown guides, JSON, images).
/// Prevents eager memory spikes at cold startup by loading assets only when requested.
class LazyAssetLoader {
  final int maxEntries;
  final AssetBundle _bundle;
  final LinkedHashMap<String, Uint8List> _byteCache = LinkedHashMap();
  final LinkedHashMap<String, String> _textCache = LinkedHashMap();

  LazyAssetLoader({
    AssetBundle? bundle,
    this.maxEntries = 16,
  }) : _bundle = bundle ?? rootBundle;

  int get cachedByteCount => _byteCache.length;
  int get cachedTextCount => _textCache.length;

  Future<Uint8List> loadBytes(String assetPath) async {
    final existing = _byteCache.remove(assetPath);
    if (existing != null) {
      _byteCache[assetPath] = existing;
      return existing;
    }
    final data = await _bundle.load(assetPath);
    final bytes = data.buffer.asUint8List();
    if (_byteCache.length >= maxEntries) {
      _byteCache.remove(_byteCache.keys.first);
    }
    _byteCache[assetPath] = bytes;
    return bytes;
  }

  Future<String> loadText(String assetPath) async {
    final existing = _textCache.remove(assetPath);
    if (existing != null) {
      _textCache[assetPath] = existing;
      return existing;
    }
    final text = await _bundle.loadString(assetPath);
    if (_textCache.length >= maxEntries) {
      _textCache.remove(_textCache.keys.first);
    }
    _textCache[assetPath] = text;
    return text;
  }

  void clear() {
    _byteCache.clear();
    _textCache.clear();
  }
}

