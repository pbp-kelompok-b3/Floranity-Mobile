import 'package:flutter/foundation.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_auth_state.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';

/// Status pemuatan data dari API untuk koleksi pribadi dan katalog spesies.
enum KoleksiLoadStatus { idle, loading, success, error }

/// State management (`ChangeNotifier`) untuk koleksi pribadi dan katalog spesies,
/// lengkap dengan fallback cache offline dan optimistic CRUD dengan rollback.
class KoleksiProvider extends ChangeNotifier {
  KoleksiProvider({required this.apiClient, this.cache, this.authState});

  final KoleksiApiClient apiClient;
  final KoleksiCache? cache;
  final KoleksiAuthState? authState;

  List<Tanaman> _koleksi = const <Tanaman>[];
  KoleksiLoadStatus _koleksiStatus = KoleksiLoadStatus.idle;
  String? _koleksiError;
  bool _koleksiFromCache = false;
  String _koleksiQuery = '';
  String _koleksiSort = 'terbaru';

  List<Spesies> _katalog = const <Spesies>[];
  KoleksiLoadStatus _katalogStatus = KoleksiLoadStatus.idle;
  String? _katalogError;
  bool _katalogFromCache = false;
  bool _katalogApiError = false;
  String _katalogQuery = '';
  String _katalogAir = '';
  String _katalogCahaya = '';
  int _katalogPage = 1;
  bool _katalogHasNext = false;

  int _koleksiRequestId = 0;
  int _sessionRevision = 0;
  int _katalogRequestId = 0;
  int _tempIdCounter = -1;

  List<Tanaman> get koleksi => List<Tanaman>.unmodifiable(_koleksi);
  KoleksiLoadStatus get koleksiStatus => _koleksiStatus;
  String? get koleksiError => _koleksiError;
  bool get koleksiFromCache => _koleksiFromCache;
  String get koleksiQuery => _koleksiQuery;
  String get koleksiSort => _koleksiSort;

  List<Spesies> get katalog => List<Spesies>.unmodifiable(_katalog);
  KoleksiLoadStatus get katalogStatus => _katalogStatus;
  String? get katalogError => _katalogError;
  bool get katalogFromCache => _katalogFromCache;
  bool get katalogApiError => _katalogApiError;
  String get katalogQuery => _katalogQuery;
  String get katalogAir => _katalogAir;
  String get katalogCahaya => _katalogCahaya;
  int get katalogPage => _katalogPage;
  bool get katalogHasNext => _katalogHasNext;

  bool get _isDefaultKoleksiView =>
      _koleksiQuery.trim().isEmpty && _koleksiSort == 'terbaru';

  bool get _isDefaultKatalogView =>
      _katalogQuery.trim().isEmpty &&
      _katalogAir.isEmpty &&
      _katalogCahaya.isEmpty &&
      _katalogPage == 1;

  List<Tanaman> _filterAndSortKoleksi(List<Tanaman> source) {
    final q = _koleksiQuery.trim().toLowerCase();
    final filtered = source.where((item) {
      if (q.isEmpty) return true;
      return item.namaPanggilan.toLowerCase().contains(q) ||
          item.namaIlmiah.toLowerCase().contains(q) ||
          item.lokasi.toLowerCase().contains(q);
    }).toList();

    switch (_koleksiSort) {
      case 'nama':
        filtered.sort(
          (a, b) => a.namaPanggilan.toLowerCase().compareTo(
            b.namaPanggilan.toLowerCase(),
          ),
        );
      case 'lama':
        filtered.sort(
          (a, b) => (a.tanggalMulai ?? '').compareTo(b.tanggalMulai ?? ''),
        );
      default:
        filtered.sort((a, b) => b.id.compareTo(a.id));
    }
    return filtered;
  }

  Future<void> _syncKoleksiCacheIfDefault() async {
    if (_isDefaultKoleksiView) {
      await cache?.saveKoleksi(_koleksi);
    }
  }

  /// Memuat daftar koleksi pribadi dari API dengan fallback cache saat gagal.
  Future<void> loadKoleksi({String? query, String? urut}) async {
    if (query != null) {
      _koleksiQuery = query;
    }
    if (urut != null) {
      _koleksiSort = urut;
    }

    if (authState != null && !authState!.isAuthenticated) {
      _koleksi = const <Tanaman>[];
      _koleksiStatus = KoleksiLoadStatus.idle;
      _koleksiError = null;
      _koleksiFromCache = false;
      notifyListeners();
      return;
    }

    final requestId = ++_koleksiRequestId;
    _koleksiStatus = KoleksiLoadStatus.loading;
    _koleksiError = null;
    notifyListeners();

    try {
      final items = await apiClient.fetchKoleksi(
        query: _koleksiQuery,
        urut: _koleksiSort,
        token: authState?.token,
      );
      if (requestId != _koleksiRequestId) return;

      _koleksi = List<Tanaman>.from(items);
      _koleksiFromCache = false;
      _koleksiStatus = KoleksiLoadStatus.success;
      _koleksiError = null;
      await _syncKoleksiCacheIfDefault();
      notifyListeners();
    } on KoleksiApiException catch (error) {
      if (requestId != _koleksiRequestId) return;

      if (error.isUnauthorized) {
        _koleksi = const <Tanaman>[];
        _koleksiStatus = KoleksiLoadStatus.idle;
        _koleksiFromCache = false;
        _koleksiError = error.message;
        await authState?.handleUnauthorized(error.message);
        notifyListeners();
        return;
      }

      await _fallbackKoleksiFromCache(error.message, requestId);
    } catch (_) {
      if (requestId != _koleksiRequestId) return;
      await _fallbackKoleksiFromCache(
        'Gagal memuat koleksi tanaman dari server.',
        requestId,
      );
    }
  }

  Future<void> _fallbackKoleksiFromCache(
    String errorMessage,
    int requestId,
  ) async {
    final cached = await cache?.loadKoleksi();
    if (requestId != _koleksiRequestId) return;
    if (cached != null && cached.isNotEmpty) {
      _koleksi = _filterAndSortKoleksi(cached);
      _koleksiFromCache = true;
      _koleksiStatus = KoleksiLoadStatus.success;
      _koleksiError = errorMessage;
    } else {
      _koleksiFromCache = false;
      _koleksiStatus = KoleksiLoadStatus.error;
      _koleksiError = errorMessage;
    }
    notifyListeners();
  }

  /// Menambahkan tanaman baru secara optimistic dan rollback jika API gagal.
  Future<Tanaman?> createTanaman(Tanaman draft) async {
    final revision = _sessionRevision;
    final previous = List<Tanaman>.from(_koleksi);
    final tempId = _tempIdCounter--;
    final optimistic = draft.copyWith(id: tempId);

    _koleksi = <Tanaman>[optimistic, ..._koleksi];
    _koleksiError = null;
    _koleksiStatus = KoleksiLoadStatus.success;
    notifyListeners();

    try {
      final created = await apiClient.createTanaman(
        draft,
        token: authState?.token,
      );
      if (revision != _sessionRevision) return null;
      final updatedList = List<Tanaman>.from(_koleksi);
      final idx = updatedList.indexWhere((item) => item.id == tempId);
      if (idx != -1) {
        updatedList[idx] = created;
      } else {
        updatedList.insert(0, created);
      }
      _koleksi = updatedList;
      _koleksiFromCache = false;
      await _syncKoleksiCacheIfDefault();
      notifyListeners();
      return created;
    } on KoleksiApiException catch (error) {
      if (revision != _sessionRevision) return null;
      _koleksi = previous;
      _koleksiError = error.message;
      if (error.isUnauthorized) {
        _koleksi = const <Tanaman>[];
        _koleksiStatus = KoleksiLoadStatus.idle;
        await authState?.handleUnauthorized(error.message);
      }
      notifyListeners();
      return null;
    } catch (_) {
      if (revision != _sessionRevision) return null;
      _koleksi = previous;
      _koleksiError = 'Gagal menambahkan tanaman. Perubahan dibatalkan.';
      notifyListeners();
      return null;
    }
  }

  /// Memperbarui tanaman secara optimistic dan rollback jika API gagal.
  Future<Tanaman?> updateTanaman(
    int id,
    Tanaman draft, {
    bool partial = false,
  }) async {
    final revision = _sessionRevision;
    final previous = List<Tanaman>.from(_koleksi);
    final optimisticList = List<Tanaman>.from(_koleksi);
    final index = optimisticList.indexWhere((item) => item.id == id);
    if (index != -1) {
      final existing = optimisticList[index];
      optimisticList[index] = draft.copyWith(
        id: id,
        jumlahJurnal: draft.jumlahJurnal == 0
            ? existing.jumlahJurnal
            : draft.jumlahJurnal,
      );
    }

    _koleksi = optimisticList;
    _koleksiError = null;
    notifyListeners();

    try {
      final saved = await apiClient.updateTanaman(
        id,
        draft,
        partial: partial,
        token: authState?.token,
      );
      if (revision != _sessionRevision) return null;
      final finalList = List<Tanaman>.from(_koleksi);
      final finalIndex = finalList.indexWhere((item) => item.id == id);
      if (finalIndex != -1) {
        finalList[finalIndex] = saved;
      } else {
        finalList.insert(0, saved);
      }
      _koleksi = finalList;
      _koleksiFromCache = false;
      await _syncKoleksiCacheIfDefault();
      notifyListeners();
      return saved;
    } on KoleksiApiException catch (error) {
      if (revision != _sessionRevision) return null;
      _koleksi = previous;
      _koleksiError = error.message;
      if (error.isUnauthorized) {
        _koleksi = const <Tanaman>[];
        _koleksiStatus = KoleksiLoadStatus.idle;
        await authState?.handleUnauthorized(error.message);
      }
      notifyListeners();
      return null;
    } catch (_) {
      if (revision != _sessionRevision) return null;
      _koleksi = previous;
      _koleksiError = 'Gagal menyimpan perubahan. Data dikembalikan.';
      notifyListeners();
      return null;
    }
  }

  /// Menghapus tanaman secara optimistic dan rollback jika API gagal.
  Future<bool> deleteTanaman(int id) async {
    final revision = _sessionRevision;
    final previous = List<Tanaman>.from(_koleksi);
    _koleksi = _koleksi.where((item) => item.id != id).toList();
    _koleksiError = null;
    notifyListeners();

    try {
      await apiClient.deleteTanaman(id, token: authState?.token);
      if (revision != _sessionRevision) return false;
      _koleksiFromCache = false;
      await _syncKoleksiCacheIfDefault();
      notifyListeners();
      return true;
    } on KoleksiApiException catch (error) {
      if (revision != _sessionRevision) return false;
      _koleksi = previous;
      _koleksiError = error.message;
      if (error.isUnauthorized) {
        _koleksi = const <Tanaman>[];
        _koleksiStatus = KoleksiLoadStatus.idle;
        await authState?.handleUnauthorized(error.message);
      }
      notifyListeners();
      return false;
    } catch (_) {
      if (revision != _sessionRevision) return false;
      _koleksi = previous;
      _koleksiError = 'Gagal menghapus tanaman. Data dikembalikan.';
      notifyListeners();
      return false;
    }
  }

  /// Mengosongkan state koleksi serta filter aktif (misal saat pengguna keluar).
  void clearKoleksiState() {
    _sessionRevision++;
    _koleksiRequestId++;
    _koleksi = const <Tanaman>[];
    _koleksiStatus = KoleksiLoadStatus.idle;
    _koleksiError = null;
    _koleksiFromCache = false;
    _koleksiQuery = '';
    _koleksiSort = 'terbaru';
    notifyListeners();
  }

  /// Memuat daftar spesies katalog publik dengan filter, paginasi, dan cache.
  Future<void> loadKatalog({
    String? query,
    String? air,
    String? cahaya,
    int? page,
  }) async {
    if (query != null) _katalogQuery = query;
    if (air != null) _katalogAir = air;
    if (cahaya != null) _katalogCahaya = cahaya;
    if (page != null) _katalogPage = page < 1 ? 1 : page;

    final requestId = ++_katalogRequestId;
    _katalogStatus = KoleksiLoadStatus.loading;
    _katalogError = null;
    notifyListeners();

    try {
      final response = await apiClient.fetchKatalog(
        query: _katalogQuery,
        air: _katalogAir,
        cahaya: _katalogCahaya,
        page: _katalogPage,
      );
      if (requestId != _katalogRequestId) return;

      _katalog = List<Spesies>.from(response.results);
      _katalogPage = response.halaman;
      _katalogHasNext = response.adaHalamanBerikut;
      _katalogApiError = response.apiError;
      _katalogFromCache = false;
      _katalogStatus = KoleksiLoadStatus.success;
      _katalogError = null;

      if (_isDefaultKatalogView) {
        await cache?.saveKatalog(response);
      }
      notifyListeners();
    } on KoleksiApiException catch (error) {
      if (requestId != _katalogRequestId) return;
      await _fallbackKatalogFromCache(error.message);
    } catch (_) {
      if (requestId != _katalogRequestId) return;
      await _fallbackKatalogFromCache('Gagal memuat katalog spesies.');
    }
  }

  Future<void> _fallbackKatalogFromCache(String errorMessage) async {
    final cached = await cache?.loadKatalog();
    if (cached != null && cached.results.isNotEmpty) {
      final q = _katalogQuery.trim().toLowerCase();
      _katalog = q.isEmpty
          ? List<Spesies>.from(cached.results)
          : cached.results
                .where(
                  (s) =>
                      s.namaUmum.toLowerCase().contains(q) ||
                      s.namaIlmiah.toLowerCase().contains(q),
                )
                .toList();
      _katalogHasNext = false;
      _katalogApiError = false;
      _katalogFromCache = true;
      _katalogStatus = KoleksiLoadStatus.success;
      _katalogError = errorMessage;
    } else {
      _katalogFromCache = false;
      _katalogStatus = KoleksiLoadStatus.error;
      _katalogError = errorMessage;
    }
    notifyListeners();
  }

  /// Mengambil detail lengkap satu spesies dari `/api/v1/katalog/<id>/`.
  Future<KatalogDetailResponse?> fetchKatalogDetail(int spesiesId) async {
    try {
      return await apiClient.fetchKatalogDetail(spesiesId);
    } on KoleksiApiException catch (error) {
      _katalogError = error.message;
      notifyListeners();
      return null;
    } catch (_) {
      _katalogError = 'Gagal memuat detail spesies.';
      notifyListeners();
      return null;
    }
  }
}
