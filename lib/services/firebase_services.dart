import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';
import '../firebase_runtime_config.dart';
import '../models/types.dart';
import 'smart_parser.dart';

class FirebaseBootstrap {
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static bool get isConfigured {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.fuchsia)) {
      return false;
    }
    final options = DefaultFirebaseOptions.currentPlatform;
    return !options.apiKey.startsWith('YOUR_') &&
        !options.appId.startsWith('YOUR_') &&
        !options.projectId.startsWith('YOUR_');
  }

  static Future<void> initialize() async {
    if (!isConfigured) return;

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    if (!kIsWeb) {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          await FirebaseAppCheck.instance.activate(
            providerAndroid: kDebugMode
                ? const AndroidDebugProvider()
                : const AndroidPlayIntegrityProvider(),
          );
          break;
        case TargetPlatform.iOS:
        case TargetPlatform.macOS:
          await FirebaseAppCheck.instance.activate(
            providerApple: kDebugMode
                ? const AppleDebugProvider()
                : const AppleDeviceCheckProvider(),
          );
          break;
        default:
          break;
      }
    }

    _initialized = true;
  }
}

class FirebaseAccountService {
  FirebaseAccountService._();
  static final FirebaseAccountService instance = FirebaseAccountService._();

  User? get currentUser => FirebaseBootstrap.isInitialized
      ? FirebaseAuth.instance.currentUser
      : null;

  Future<User> signInWithGoogle() async {
    if (!FirebaseBootstrap.isInitialized) {
      throw StateError('Connect a Firebase project before signing in.');
    }
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.macOS)) {
      throw UnsupportedError(
        'Google sign-in is currently supported on Android and Apple devices.',
      );
    }

    final googleSignIn = GoogleSignIn.instance;
    await googleSignIn.initialize(
      clientId: FirebaseRuntimeConfig.googleSignInIosClientId.isEmpty
          ? null
          : FirebaseRuntimeConfig.googleSignInIosClientId,
      serverClientId: FirebaseRuntimeConfig.googleSignInServerClientId.isEmpty
          ? null
          : FirebaseRuntimeConfig.googleSignInServerClientId,
    );
    final account = await googleSignIn.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google sign-in did not return an ID token.');
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final result = await FirebaseAuth.instance.signInWithCredential(credential);
    final user = result.user;
    if (user == null) {
      throw StateError('Firebase sign-in completed without a user.');
    }
    return user;
  }

  Future<void> signOut() async {
    if (!FirebaseBootstrap.isInitialized) return;
    await FirebaseAuth.instance.signOut();
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      await GoogleSignIn.instance.signOut();
    }
  }
}

class FirebaseDataService {
  FirebaseDataService._();
  static final FirebaseDataService instance = FirebaseDataService._();

  static const collectionKeys = [
    'categories',
    'transactions',
    'goals',
    'debts',
    'assets',
    'wallets',
    'recurringProfiles',
    'notificationLog',
    'settings',
  ];

  DocumentReference<Map<String, dynamic>> get _userDocument {
    final user = FirebaseAccountService.instance.currentUser;
    if (user == null) throw StateError('Sign in before syncing data.');
    return FirebaseFirestore.instance.collection('users').doc(user.uid);
  }

  CollectionReference<Map<String, dynamic>> _items(String key) =>
      _userDocument.collection('data').doc(key).collection('items');

  Future<Map<String, dynamic>?> readSnapshot() async {
    const serverOnly = GetOptions(source: Source.server);
    final marker = await _userDocument
        .collection('metadata')
        .doc('sync')
        .get(serverOnly);
    if (marker.data()?['initialized'] != true) return null;

    final snapshot = <String, dynamic>{};
    for (final key in collectionKeys) {
      final docs = await _items(key).get(serverOnly);
      if (key == 'settings') {
        snapshot[key] = docs.docs.isEmpty
            ? <String, dynamic>{}
            : (docs.docs.first.data()['value'] as Map<String, dynamic>? ??
                  <String, dynamic>{});
      } else {
        final orderedDocs = [...docs.docs]
          ..sort((left, right) {
            final leftOrder = left.data()['_syncOrder'];
            final rightOrder = right.data()['_syncOrder'];
            return (leftOrder is num ? leftOrder.toInt() : 0).compareTo(
              rightOrder is num ? rightOrder.toInt() : 0,
            );
          });
        snapshot[key] = orderedDocs.map((doc) {
          final item = doc.data();
          item.remove('_syncOrder');
          return item;
        }).toList();
      }
    }
    return snapshot;
  }

  Future<void> writeSnapshot(Map<String, dynamic> snapshot) async {
    for (final key in collectionKeys) {
      await writeCollection(key, snapshot[key]);
    }
    await _userDocument.collection('metadata').doc('sync').set({
      'initialized': true,
      'schemaVersion': 1,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> writeCollection(
    String key,
    dynamic value, {
    dynamic previousValue,
  }) async {
    if (!collectionKeys.contains(key)) {
      throw ArgumentError.value(key, 'key', 'Unknown sync collection.');
    }

    final collection = _items(key);
    var batch = FirebaseFirestore.instance.batch();
    var operationCount = 0;

    Future<void> commitBatch() async {
      if (operationCount == 0) return;
      await batch.commit();
      batch = FirebaseFirestore.instance.batch();
      operationCount = 0;
    }

    if (key == 'settings') {
      final document = collection.doc('settings');
      batch.set(document, {'value': value as Map<String, dynamic>});
      operationCount++;
    } else {
      if (value is! List) {
        throw FormatException('Expected a list for "$key" sync data.');
      }
      final oldItems = <String, Map<String, dynamic>>{};
      final oldOrder = <String, int>{};
      if (previousValue is List) {
        for (var index = 0; index < previousValue.length; index++) {
          final item = previousValue[index];
          if (item is Map<String, dynamic>) {
            final id = item['id']?.toString();
            if (id != null && id.isNotEmpty && !id.contains('/')) {
              oldItems[id] = item;
              oldOrder[id] = index;
            }
          }
        }
      }
      final incomingIds = <String>{};
      for (var index = 0; index < value.length; index++) {
        final item = value[index];
        if (item is! Map<String, dynamic>) {
          throw FormatException('Invalid item in "$key" sync data.');
        }
        final id = item['id']?.toString();
        if (id == null || id.isEmpty || id.contains('/')) {
          throw FormatException('Invalid item ID in "$key" sync data.');
        }
        incomingIds.add(id);
        if (previousValue == null ||
            jsonEncode(oldItems[id]) != jsonEncode(item) ||
            oldOrder[id] != index) {
          batch.set(collection.doc(id), {...item, '_syncOrder': index});
          operationCount++;
        }
        if (operationCount == 400) {
          await commitBatch();
        }
      }
      if (previousValue != null) {
        for (final id in oldItems.keys) {
          if (!incomingIds.contains(id)) {
            batch.delete(collection.doc(id));
            operationCount++;
            if (operationCount == 400) {
              await commitBatch();
            }
          }
        }
      } else {
        final existing = await collection.get();
        for (final document in existing.docs) {
          if (!incomingIds.contains(document.id)) {
            batch.delete(document.reference);
            operationCount++;
            if (operationCount == 400) {
              await commitBatch();
            }
          }
        }
      }
    }

    await commitBatch();
  }
}

class FirebaseVoiceCommandService {
  FirebaseVoiceCommandService._();
  static final FirebaseVoiceCommandService instance =
      FirebaseVoiceCommandService._();

  bool get isAvailable =>
      FirebaseBootstrap.isInitialized &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<GenerativeModel> _model(List<String> categoryIds) async {
    if (!isAvailable) {
      throw StateError(
        'Firebase AI is unavailable. Configure Firebase on this device first.',
      );
    }
    return FirebaseAI.googleAI().generativeModel(
      model: 'gemini-4-hydrogen',
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: Schema.object(
          properties: {
            'intent': Schema.enumString(
              enumValues: ['transaction', 'query', 'unknown'],
            ),
            'amount': Schema.number(minimum: 0),
            'type': Schema.enumString(enumValues: ['expense', 'income']),
            'categoryId': Schema.enumString(enumValues: categoryIds),
            'note': Schema.string(),
            'confidence': Schema.number(minimum: 0, maximum: 1),
            'queryType': Schema.enumString(
              enumValues: [
                'spend_category',
                'spend_total',
                'balance',
                'budget_status',
              ],
              nullable: true,
            ),
            'queryTarget': Schema.string(nullable: true),
            'timePeriod': Schema.enumString(
              enumValues: ['today', 'week', 'month', 'year', 'all'],
            ),
          },
          optionalProperties: const ['queryType', 'queryTarget'],
        ),
        temperature: 0.1,
        maxOutputTokens: 256,
      ),
    );
  }

  Future<SmartParseResult> interpret({
    required String transcript,
    required List<String> categoryIds,
  }) async {
    final model = await _model(categoryIds);
    final prompt =
        '''
Interpret this personal-finance voice command. Return only one JSON object with:
intent ("transaction" or "query"), amount (number, 0 for queries), type ("expense" or "income"),
categoryId (one of the allowed IDs), note (short description), confidence (0 to 1),
queryType (one of "spend_category", "spend_total", "balance", "budget_status", or null),
queryTarget (category ID or null), timePeriod ("today", "week", "month", "year", or "all").
Do not invent an amount. For unclear or unsupported commands use intent "unknown".
Allowed category IDs: ${categoryIds.join(', ')}.
Command: $transcript
''';
    final response = await model.generateContent([Content.text(prompt)]);
    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw const FormatException('AI returned an empty voice-command result.');
    }
    final parsed = decodeResponse(text, categoryIds.toSet());
    return SmartParseResult(
      amount: (parsed['amount'] as num?)?.toDouble() ?? 0,
      type: parsed['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      categoryId: parsed['categoryId'] as String? ?? 'other',
      note: parsed['note'] as String? ?? transcript,
      confidence: parsed['confidence'] as double,
      isQuery: parsed['isQuery'] as bool,
      queryType: parsed['queryType'] as String?,
      queryTarget: parsed['queryTarget'] as String?,
      timePeriod: parsed['timePeriod'] as String?,
    );
  }

  static Map<String, dynamic> decodeResponse(
    String response,
    Set<String> categoryIds,
  ) {
    final decoded = jsonDecode(response);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('AI returned an invalid command object.');
    }

    const intents = {'transaction', 'query'};
    const transactionTypes = {'expense', 'income'};
    const queryTypes = {
      'spend_category',
      'spend_total',
      'balance',
      'budget_status',
    };
    const periods = {'today', 'week', 'month', 'year', 'all'};

    if (!intents.contains(decoded['intent'])) {
      throw const FormatException('AI could not identify a supported command.');
    }
    final confidence = (decoded['confidence'] as num?)?.toDouble() ?? 0;
    if (confidence < 0.5 || confidence > 1) {
      throw const FormatException(
        'AI could not confidently parse that command.',
      );
    }

    final type = decoded['type'];
    if (!transactionTypes.contains(type)) {
      throw const FormatException(
        'AI returned an unsupported transaction type.',
      );
    }
    final category = decoded['categoryId']?.toString();
    final categoryId = category != null && categoryIds.contains(category)
        ? category
        : 'other';
    final period = periods.contains(decoded['timePeriod'])
        ? decoded['timePeriod'] as String
        : 'month';
    final queryType = decoded['queryType'];

    if (decoded['intent'] == 'query') {
      if (!queryTypes.contains(queryType)) {
        throw const FormatException(
          'AI returned an unsupported finance query.',
        );
      }
      final queryTarget = decoded['queryTarget']?.toString();
      return {
        'isQuery': true,
        'queryType': queryType,
        'queryTarget': queryTarget != null && categoryIds.contains(queryTarget)
            ? queryTarget
            : null,
        'timePeriod': period,
        'confidence': confidence,
      };
    }

    final amount = decoded['amount'];
    if (amount is! num || !amount.isFinite || amount <= 0) {
      throw const FormatException(
        'AI did not find a valid transaction amount.',
      );
    }
    return {
      'isQuery': false,
      'amount': amount.toDouble(),
      'type': type,
      'categoryId': categoryId,
      'note': decoded['note']?.toString().trim() ?? '',
      'confidence': confidence,
    };
  }
}
