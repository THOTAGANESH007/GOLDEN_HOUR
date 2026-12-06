import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/network_monitor.dart';
import '../../../core/services/sync_queue.dart';
import 'profile_models.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  final syncQueue = ref.watch(syncQueueProvider);
  final networkMonitor = ref.watch(networkMonitorProvider);
  return ProfileRepository(
    client,
    syncQueue: syncQueue,
    networkMonitor: networkMonitor,
  );
});

class ProfileRepository {
  static const String _profileCacheKey = 'profile:me';
  static const String _contactsCacheKey = 'contacts:list';

  final ApiClient _client;
  final SyncQueue? _syncQueue;
  final NetworkMonitor? _networkMonitor;

  ProfileRepository(
    this._client, {
    SyncQueue? syncQueue,
    NetworkMonitor? networkMonitor,
  })  : _syncQueue = syncQueue,
        _networkMonitor = networkMonitor;

  Dio get _dio => _client.dio;

  bool get _isOffline => _networkMonitor?.isOnline == false;

  bool _isConnectivityError(DioException e) {
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        (e.type == DioExceptionType.unknown && e.error is SocketException);
  }

  Future<PatientProfile> getProfile() async {
    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      final cached = await queue.getCachedEntity(_profileCacheKey);
      if (cached != null) return PatientProfile.fromJson(cached);
    }

    try {
      final response = await _dio.get('/profile/me');
      final jsonMap = Map<String, dynamic>.from(response.data as Map);
      if (queue != null) {
        await queue.cacheEntity(_profileCacheKey, jsonMap);
      }
      return PatientProfile.fromJson(jsonMap);
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        final cached = await queue.getCachedEntity(_profileCacheKey);
        if (cached != null) return PatientProfile.fromJson(cached);
      }
      throw _handleError(e);
    }
  }

  Future<PatientProfile> updateProfile(Map<String, dynamic> data) async {
    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      return _queueOfflineProfileUpdate(queue, data);
    }

    try {
      final response = await _dio.put('/profile/me', data: data);
      final jsonMap = Map<String, dynamic>.from(response.data as Map);
      if (queue != null) {
        await queue.cacheEntity(_profileCacheKey, jsonMap);
      }
      return PatientProfile.fromJson(jsonMap);
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        return _queueOfflineProfileUpdate(queue, data);
      }
      throw _handleError(e);
    }
  }

  Future<PatientProfile> _queueOfflineProfileUpdate(
    SyncQueue queue,
    Map<String, dynamic> data,
  ) async {
    final now = DateTime.now().toUtc();
    await queue.enqueue(
      SyncAction(
        id: 'act-profile-${now.microsecondsSinceEpoch}',
        entityType: SyncEntityType.profile,
        entityKey: 'profile:me',
        operation: SyncOperation.update,
        payload: data,
        timestamp: now,
      ),
    );
    final cached = await queue.getCachedEntity(_profileCacheKey) ?? {};
    final merged = <String, dynamic>{
      ...cached,
      ...data,
      'updated_at': now.toIso8601String(),
    };
    await queue.cacheEntity(_profileCacheKey, merged);
    return PatientProfile.fromJson(merged);
  }

  Future<PatientProfile> uploadPhoto(String filePath) async {
    try {
      final fileName = filePath.split('/').last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
      });
      final response = await _dio.post('/profile/photo', data: formData);
      return PatientProfile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<PatientProfile> deletePhoto() async {
    try {
      final response = await _dio.delete('/profile/photo');
      return PatientProfile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<PatientProfile> updatePrivacy({
    bool? showName,
    bool? showDob,
    bool? showPhoto,
    bool? showInsurance,
  }) async {
    final payload = <String, dynamic>{};
    if (showName != null) payload['show_name'] = showName;
    if (showDob != null) payload['show_dob'] = showDob;
    if (showPhoto != null) payload['show_photo'] = showPhoto;
    if (showInsurance != null) payload['show_insurance'] = showInsurance;

    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      return _queueOfflinePrivacyUpdate(queue, payload);
    }

    try {
      final response = await _dio.patch('/profile/me/privacy', data: payload);
      final jsonMap = Map<String, dynamic>.from(response.data as Map);
      if (queue != null) {
        await queue.cacheEntity(_profileCacheKey, jsonMap);
      }
      return PatientProfile.fromJson(jsonMap);
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        return _queueOfflinePrivacyUpdate(queue, payload);
      }
      throw _handleError(e);
    }
  }

  Future<PatientProfile> _queueOfflinePrivacyUpdate(
    SyncQueue queue,
    Map<String, dynamic> payload,
  ) async {
    final now = DateTime.now().toUtc();
    await queue.enqueue(
      SyncAction(
        id: 'act-privacy-${now.microsecondsSinceEpoch}',
        entityType: SyncEntityType.profile,
        entityKey: 'privacy:me',
        operation: SyncOperation.update,
        payload: payload,
        timestamp: now,
      ),
    );
    final cached = await queue.getCachedEntity(_profileCacheKey) ?? {};
    final merged = <String, dynamic>{
      ...cached,
      ...payload,
      'updated_at': now.toIso8601String(),
    };
    await queue.cacheEntity(_profileCacheKey, merged);
    return PatientProfile.fromJson(merged);
  }

  Future<PatientProfile> updateQrStatus(bool isActive) async {
    try {
      final response = await _dio.patch(
        '/profile/me/status',
        data: {'qr_is_active': isActive},
      );
      return PatientProfile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<ProfileCompletion> getCompletion() async {
    try {
      final response = await _dio.get('/profile/completion');
      return ProfileCompletion.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<EmergencyContact>> getContacts() async {
    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      final cached = await queue.getCachedList(_contactsCacheKey);
      return cached.map(EmergencyContact.fromJson).toList();
    }

    try {
      final response = await _dio.get('/profile/contacts');
      final list = response.data as List<dynamic>;
      final maps =
          list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
      if (queue != null) {
        await queue.cacheList(_contactsCacheKey, maps);
      }
      return maps.map(EmergencyContact.fromJson).toList();
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        final cached = await queue.getCachedList(_contactsCacheKey);
        return cached.map(EmergencyContact.fromJson).toList();
      }
      throw _handleError(e);
    }
  }

  Future<EmergencyContact> addContact(EmergencyContact contact) async {
    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      return _queueOfflineAddContact(queue, contact);
    }

    try {
      final response = await _dio.post('/profile/contacts', data: contact.toJson());
      final created =
          EmergencyContact.fromJson(response.data as Map<String, dynamic>);
      if (queue != null) {
        final existing = await queue.getCachedList(_contactsCacheKey);
        await queue.cacheList(
          _contactsCacheKey,
          [...existing, created.toJson()],
        );
      }
      return created;
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        return _queueOfflineAddContact(queue, contact);
      }
      throw _handleError(e);
    }
  }

  Future<EmergencyContact> _queueOfflineAddContact(
    SyncQueue queue,
    EmergencyContact contact,
  ) async {
    final now = DateTime.now().toUtc();
    final tempId = contact.id ?? 'local-contact-${now.microsecondsSinceEpoch}';
    final offlineContact = contact.copyWith(id: tempId);
    await queue.enqueue(
      SyncAction(
        id: 'act-contact-add-${now.microsecondsSinceEpoch}',
        entityType: SyncEntityType.contact,
        entityKey: 'contact:$tempId',
        operation: SyncOperation.create,
        payload: offlineContact.toJson(),
        timestamp: now,
      ),
    );
    final existing = await queue.getCachedList(_contactsCacheKey);
    await queue.cacheList(
      _contactsCacheKey,
      [...existing, offlineContact.toJson()],
    );
    return offlineContact;
  }

  Future<EmergencyContact> updateContact(
    String contactId,
    Map<String, dynamic> updates,
  ) async {
    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      return _queueOfflineUpdateContact(queue, contactId, updates);
    }

    try {
      final response = await _dio.put('/profile/contacts/$contactId', data: updates);
      final updated =
          EmergencyContact.fromJson(response.data as Map<String, dynamic>);
      if (queue != null) {
        final existing = await queue.getCachedList(_contactsCacheKey);
        await queue.cacheList(
          _contactsCacheKey,
          existing
              .map((c) => c['id'] == contactId ? updated.toJson() : c)
              .toList(),
        );
      }
      return updated;
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        return _queueOfflineUpdateContact(queue, contactId, updates);
      }
      throw _handleError(e);
    }
  }

  Future<EmergencyContact> _queueOfflineUpdateContact(
    SyncQueue queue,
    String contactId,
    Map<String, dynamic> updates,
  ) async {
    final now = DateTime.now().toUtc();
    await queue.enqueue(
      SyncAction(
        id: 'act-contact-upd-$contactId-${now.microsecondsSinceEpoch}',
        entityType: SyncEntityType.contact,
        entityKey: 'contact:$contactId',
        operation: SyncOperation.update,
        payload: {'id': contactId, ...updates},
        timestamp: now,
      ),
    );
    final existing = await queue.getCachedList(_contactsCacheKey);
    Map<String, dynamic>? updatedJson;
    final next = existing.map((c) {
      if (c['id'] == contactId) {
        final merged = <String, dynamic>{...c, ...updates};
        updatedJson = merged;
        return merged;
      }
      return c;
    }).toList();
    await queue.cacheList(_contactsCacheKey, next);
    return EmergencyContact.fromJson(
      updatedJson ?? {'id': contactId, ...updates},
    );
  }

  Future<void> deleteContact(String contactId) async {
    final queue = _syncQueue;
    if (_isOffline && queue != null) {
      await _queueOfflineDeleteContact(queue, contactId);
      return;
    }

    try {
      await _dio.delete('/profile/contacts/$contactId');
      if (queue != null) {
        final existing = await queue.getCachedList(_contactsCacheKey);
        await queue.cacheList(
          _contactsCacheKey,
          existing.where((c) => c['id'] != contactId).toList(),
        );
      }
    } on DioException catch (e) {
      if (queue != null && _isConnectivityError(e)) {
        _networkMonitor?.setOnline(false);
        await _queueOfflineDeleteContact(queue, contactId);
        return;
      }
      throw _handleError(e);
    }
  }

  Future<void> _queueOfflineDeleteContact(
    SyncQueue queue,
    String contactId,
  ) async {
    final now = DateTime.now().toUtc();
    await queue.enqueue(
      SyncAction(
        id: 'act-contact-del-$contactId-${now.microsecondsSinceEpoch}',
        entityType: SyncEntityType.contact,
        entityKey: 'contact:$contactId',
        operation: SyncOperation.delete,
        payload: {'id': contactId},
        timestamp: now,
      ),
    );
    final existing = await queue.getCachedList(_contactsCacheKey);
    await queue.cacheList(
      _contactsCacheKey,
      existing.where((c) => c['id'] != contactId).toList(),
    );
  }

  // ── Contact Groups ──────────────────────────────────────────────────────────

  Future<List<ContactGroup>> getContactGroups() async {
    try {
      final response = await _dio.get('/contacts/groups');
      final list = response.data as List<dynamic>;
      return list
          .map((item) => ContactGroup.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<ContactGroup> createContactGroup(String name, {String? description}) async {
    try {
      final response = await _dio.post(
        '/contacts/groups',
        data: {
          'name': name,
          if (description != null) 'description': description,
        },
      );
      return ContactGroup.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<ContactGroup> updateContactGroup(
    String groupId, {
    String? name,
    String? description,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (name != null) payload['name'] = name;
      if (description != null) payload['description'] = description;
      final response = await _dio.put('/contacts/groups/$groupId', data: payload);
      return ContactGroup.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> deleteContactGroup(String groupId) async {
    try {
      await _dio.delete('/contacts/groups/$groupId');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<ContactGroup> addContactToGroup(String groupId, String contactId) async {
    try {
      final response = await _dio.post('/contacts/groups/$groupId/members/$contactId');
      return ContactGroup.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<ContactGroup> removeContactFromGroup(String groupId, String contactId) async {
    try {
      final response = await _dio.delete('/contacts/groups/$groupId/members/$contactId');
      return ContactGroup.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<BroadcastResult> broadcastEmergencyAlert({
    String? groupId,
    String? message,
    double? lat,
    double? lng,
    String? address,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (groupId != null) 'group_id': groupId,
        if (message != null) 'message': message,
        if (lat != null) 'location_lat': lat,
        if (lng != null) 'location_lng': lng,
        if (address != null) 'location_address': address,
      };
      final response = await _dio.post('/contacts/broadcast', data: payload);
      return BroadcastResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException e) {
    final msg = e.response?.data is Map
        ? (e.response?.data['detail']?.toString() ?? e.message)
        : e.message;
    return Exception(msg ?? 'Profile request failed');
  }
}
