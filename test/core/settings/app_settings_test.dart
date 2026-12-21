import 'dart:convert';

import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/settings/app_settings.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The settings the server names for the app: typed, each with its
/// default, read in the sync and kept per session.
void main() {
  const real = UserSession(
    id: 'user-1',
    username: 'field-user',
    activated: true,
    authorities: ['ROLE_USER'],
    activityUIDs: ['activity-1'],
    userTeamsUIDs: ['team-1'],
    managedTeamsUIDs: [],
    userGroupsUIDs: [],
    userFormsUIDs: ['form-1'],
  );
  final practice = real.asPractice(DateTime(2026, 12, 21, 8));

  late SharedPreferences prefs;

  AppSettingsStore storeFor(UserSession? session) =>
      AppSettingsStore.forSession(prefs, () => session);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('reading the server\'s object', () {
    test(
        'the defaults: move and split on, the place question on, forms, a '
        'sync a day, sharing on, a due sync behind the home', () {
      for (final settings in [
        AppSettings.defaults,
        AppSettings.fromJson(const {}),
      ]) {
        expect(settings.moveSplit, isTrue);
        expect(settings.startConfirmation, isTrue);
        expect(settings.home, HomeLayout.forms);
        expect(settings.syncIntervalHours, 24);
        expect(settings.syncInterval, const Duration(hours: 24));
        expect(settings.share, isTrue);
        expect(settings.backgroundSync, isTrue);
      }
    });

    test('each known name in its type', () {
      final settings = AppSettings.fromJson(const {
        'moveSplit': false,
        'startConfirmation': false,
        'home': 'places',
        'syncIntervalHours': 48,
        'share': false,
        'backgroundSync': false,
      });

      expect(settings.backgroundSync, isFalse);
      expect(settings.moveSplit, isFalse);
      expect(settings.startConfirmation, isFalse);
      expect(settings.home, HomeLayout.places);
      expect(settings.syncIntervalHours, 48);
      expect(settings.share, isFalse);
    });

    test('a name the app does not know is ignored', () {
      final settings = AppSettings.fromJson(const {
        'laterSetting': false,
        'anotherLaterSetting': false,
        'moveSplit': false,
      });

      expect(settings.moveSplit, isFalse);
      expect(settings.startConfirmation, isTrue);
    });

    test('a value the app cannot use is the default', () {
      final settings = AppSettings.fromJson(const {
        'moveSplit': 'false',
        'startConfirmation': 0,
        'home': 'Places',
        'syncIntervalHours': '48',
        'share': 'false',
        'backgroundSync': 'false',
      });

      expect(settings.backgroundSync, isTrue);
      expect(settings.moveSplit, isTrue);
      expect(settings.startConfirmation, isTrue);
      expect(settings.home, HomeLayout.forms);
      expect(settings.syncIntervalHours, 24);
      expect(settings.share, isTrue);
    });

    test('the sync interval holds from 1 to 720 hours, a whole number', () {
      int hours(Object? value) =>
          AppSettings.fromJson({'syncIntervalHours': value}).syncIntervalHours;

      expect(hours(1), 1);
      expect(hours(720), 720);
      expect(hours(48.0), 48, reason: 'a whole number written with a point');
      expect(hours(0), 24);
      expect(hours(-6), 24);
      expect(hours(721), 24);
      expect(hours(1.5), 24);
      expect(hours(null), 24);
    });
  });

  group('the store', () {
    test('holds the defaults before any answer, and without a session', () {
      expect(storeFor(real).current.moveSplit, isTrue);
      expect(storeFor(null).current.syncIntervalHours, 24);
    });

    test('keeps the last answer per session: practice apart', () async {
      await storeFor(real).keep({'moveSplit': false});

      expect(storeFor(real).current.moveSplit, isFalse);
      expect(storeFor(practice).current.moveSplit, isTrue);
    });

    test('a stored answer it cannot read is the defaults', () async {
      await prefs.setString('${AppSettingsStore.key}:${real.localId}', '[1,');

      expect(storeFor(real).current.moveSplit, isTrue);
    });
  });

  group('the reader', () {
    test('keeps an object the server answers, whole', () async {
      final client = _Server((_) => {'moveSplit': false, 'later': 1});

      await AppSettingsReader(client, storeFor(real)).refresh();

      expect(client.asked, ['appSettings']);
      expect(storeFor(real).current.moveSplit, isFalse);
      expect(jsonDecode(prefs.getString('${AppSettingsStore.key}:field-user')!),
          {'moveSplit': false, 'later': 1});
    });

    for (final (what, answer) in [
      ('a 404 (servers before the route)', _notFound),
      ('a server error', _serverError),
      ('an answer that is not an object', (_) => ['moveSplit']),
      ('an empty answer', (_) => ''),
    ]) {
      test('$what keeps the last answer, and throws nothing', () async {
        await storeFor(real).keep({'syncIntervalHours': 6});

        await AppSettingsReader(_Server(answer), storeFor(real)).refresh();

        expect(storeFor(real).current.syncIntervalHours, 6);
      });
    }

    test(
        'one value JSON cannot hold (a number too large, read as infinity) '
        'leaves out only its own name: the others are kept', () async {
      final client = _Server(
          (_) => {'moveSplit': false, 'syncIntervalHours': double.infinity});

      await AppSettingsReader(client, storeFor(real)).refresh();

      expect(storeFor(real).current.moveSplit, isFalse);
      expect(storeFor(real).current.syncIntervalHours,
          AppSettings.defaults.syncIntervalHours);
    });

    test(
        'no connection keeps the last answer, and throws: the sync run stops '
        'there', () async {
      await storeFor(real).keep({'syncIntervalHours': 6});

      await expectLater(
          AppSettingsReader(_Server(_noConnection), storeFor(real)).refresh(),
          throwsA(predicate(isConnectionFailure)));

      expect(storeFor(real).current.syncIntervalHours, 6);
    });

    test('a 404 before any answer leaves the defaults', () async {
      await AppSettingsReader(_Server(_notFound), storeFor(real)).refresh();

      expect(storeFor(real).current.moveSplit, isTrue);
      expect(prefs.getKeys(), isEmpty);
    });
  });
}

Object? _notFound(RequestOptions options) => throw NetworkHttpError.error(
    Response(requestOptions: options, statusCode: 404, data: ''));

Object? _serverError(RequestOptions options) => throw NetworkHttpError.error(
    Response(requestOptions: options, statusCode: 500, data: ''));

Object? _noConnection(RequestOptions options) =>
    throw NetworkHttpError.fromDioException(DioException(
        requestOptions: options, type: DioExceptionType.connectionError));

/// A server whose answer to each request is [answer]'s.
class _Server extends HttpClient<dynamic> {
  _Server(this.answer);

  final Object? Function(RequestOptions options) answer;
  final asked = <String>[];

  @override
  Future<Response<dynamic>> request({
    required String resourceName,
    String? path,
    required String method,
    Object? data,
    Map<String, dynamic>? headers,
  }) async {
    asked.add(resourceName);
    final options = RequestOptions(path: '/api/v1/$resourceName');
    return Response(
        requestOptions: options, statusCode: 200, data: answer(options));
  }
}
