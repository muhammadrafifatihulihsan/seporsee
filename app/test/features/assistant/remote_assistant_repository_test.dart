import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seporsee/core/auth/auth_session.dart';
import 'package:seporsee/core/auth/session_storage.dart';
import 'package:seporsee/core/error/result.dart';
import 'package:seporsee/core/network/api_endpoints.dart';
import 'package:seporsee/core/network/seporsee_api_client.dart';
import 'package:seporsee/features/assistant/data/remote_assistant_repository.dart';
import 'package:seporsee/features/assistant/domain/entities/assistant_models.dart';

void main() {
  group('RemoteAssistantRepository', () {
    test(
      'membuat percakapan, mengalirkan SSE status/delta/done, dan menyelesaikan proposal',
      () async {
        final now = DateTime.now().toUtc();
        final storage = InMemorySessionStorage(
          initialSession: AuthSession(
            accountId: 'acc-1',
            accessToken: 'tok-1',
            refreshToken: 'ref-1',
            accessExpiresAt: now.add(const Duration(minutes: 15)),
            refreshExpiresAt: now.add(const Duration(days: 30)),
          ),
        );
        const convId = '00000000-0000-4000-8000-000000000030';
        const propId = '00000000-0000-4000-8000-000000000035';

        final mockClient = MockClient.streaming((request, bodyStream) async {
          final reqBody = await bodyStream.bytesToString();
          if (request.url.path == ApiEndpoints.conversations && request.method == 'POST') {
            final parsed = jsonDecode(reqBody) as Map<String, dynamic>;
            expect(parsed['mode'], 'comparison');
            return http.StreamedResponse(
              Stream<List<int>>.value(
                utf8.encode(
                  jsonEncode(<String, dynamic>{
                    'conversationId': convId,
                    'mode': 'comparison',
                    'title': 'Tempe Goreng vs Rebus',
                    'scanId': null,
                    'scanRevision': null,
                    'journalEntryId': null,
                    'updatedAt': now.toIso8601String(),
                  }),
                ),
              ),
              201,
            );
          }

          if (request.url.path == ApiEndpoints.conversationMessagesStream(convId)) {
            final donePayload = <String, dynamic>{
              'userMessage': <String, dynamic>{
                'messageId': 'm-1',
                'role': 'user',
                'mode': 'comparison',
                'content': 'Bandingkan tempe goreng dan rebus',
                'structured': null,
                'createdAt': now.toIso8601String(),
              },
              'assistantMessage': <String, dynamic>{
                'messageId': 'm-2',
                'role': 'assistant',
                'mode': 'comparison',
                'content': 'Tempe rebus lebih rendah lemak dibanding tempe goreng.',
                'structured': <String, dynamic>{
                  'summary': 'Tempe rebus lebih rendah lemak dibanding tempe goreng.',
                  'comparisonTable': <String, dynamic>{
                    'basisLabel': 'per 100 g',
                    'leftLabel': 'Tempe Goreng',
                    'rightLabel': 'Tempe Rebus',
                    'rows': <Map<String, String>>[
                      <String, String>{
                        'nutrient': 'Energi (kkal)',
                        'leftValue': '350',
                        'rightValue': '193',
                      },
                      <String, String>{
                        'nutrient': 'Protein (g)',
                        'leftValue': '20.5',
                        'rightValue': '19.0',
                      },
                      <String, String>{
                        'nutrient': 'Lemak (g)',
                        'leftValue': '24.0',
                        'rightValue': '7.5',
                      },
                      <String, String>{
                        'nutrient': 'Karbohidrat (g)',
                        'leftValue': '12.0',
                        'rightValue': '11.5',
                      },
                    ],
                  },
                  'allergyNotice': 'Perhatian: tempe berbahan kedelai.',
                  'educationNotice': 'Edukasi gizi umum, bukan saran medis.',
                  'citations': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'citationKey': 'TKPI-1',
                      'kind': 'catalog',
                      'title': 'TKPI Kemenkes RI',
                      'publisher': 'Kementerian Kesehatan RI',
                      'version': '2020',
                      'pageNumber': null,
                      'excerpt': 'Komposisi tempe per 100 g.',
                    },
                  ],
                  'journalPatternNote': null,
                  'preferenceProposal': <String, dynamic>{
                    'proposalId': propId,
                    'preferenceKey': 'taste_preference',
                    'proposedValue': 'sweet_options',
                    'reason': 'Menyukai rasa manis',
                    'status': 'pending',
                  },
                  'mutationBlocked': false,
                },
                'createdAt': now.toIso8601String(),
              },
            };
            final sse =
                'event: status\n'
                'data: {"stage":"retrieving","message":"Mencari katalog..."}\n\n'
                'event: delta\n'
                'data: {"index":0,"text":"Tempe rebus "}\n\n'
                'event: done\n'
                'data: ${jsonEncode(donePayload)}\n\n';
            return http.StreamedResponse(
              Stream<List<int>>.value(utf8.encode(sse)),
              200,
              headers: const <String, String>{'content-type': 'text/event-stream'},
            );
          }

          if (request.url.path ==
              ApiEndpoints.conversationPreferenceProposalResolve(convId, propId)) {
            return http.StreamedResponse(
              Stream<List<int>>.value(
                utf8.encode(
                  jsonEncode(<String, dynamic>{
                    'proposalId': propId,
                    'preferenceKey': 'taste_preference',
                    'proposedValue': 'sweet_options',
                    'status': 'confirmed',
                    'resolvedAt': now.toIso8601String(),
                  }),
                ),
              ),
              200,
            );
          }

          if (request.url.path == ApiEndpoints.knowledgeSearch) {
            return http.StreamedResponse(
              Stream<List<int>>.value(
                utf8.encode(
                  jsonEncode(<String, dynamic>{
                    'passages': <Map<String, dynamic>>[
                      <String, dynamic>{
                        'chunkId': 'c-1',
                        'citationKey': 'bgn-p2',
                        'documentTitle': 'Peraturan BGN No 5 Tahun 2026',
                        'publisher': 'Badan Gizi Nasional',
                        'versionLabel': '2026',
                        'pageNumber': 2,
                        'excerpt': 'Standar pemenuhan gizi seimbang.',
                      },
                    ],
                  }),
                ),
              ),
              200,
            );
          }

          return http.StreamedResponse(Stream<List<int>>.value(utf8.encode('{}')), 404);
        });

        final api = SeporseeApiClient(
          baseUri: Uri.parse('http://127.0.0.1:8888'),
          httpClient: mockClient,
          sessionStorage: storage,
        );
        final repo = RemoteAssistantRepository(apiClient: api);

        final created = await repo.createConversation(
          mode: AssistantMode.comparison,
          title: 'Tempe Goreng vs Rebus',
        );
        expect(created, isA<Success<AssistantConversationSummary>>());

        final updates = await repo
            .streamMessage(
              conversationId: convId,
              mode: AssistantMode.comparison,
              message: 'Bandingkan tempe goreng dan rebus',
            )
            .toList();
        expect(updates.length, 3);
        final done = updates.last as AssistantStreamDone;
        expect(done.assistantMessage.structured?.comparisonTable?.rows.length, 4);
        expect(done.assistantMessage.structured?.citations.length, 1);
        expect(done.assistantMessage.structured?.preferenceProposal?.proposalId, propId);

        final resolved = await repo.resolvePreferenceProposal(
          conversationId: convId,
          proposalId: propId,
          action: 'confirm',
        );
        expect(resolved.valueOrNull?.status, 'confirmed');

        final passages = await repo.searchKnowledge('gizi seimbang');
        expect(passages.valueOrNull?.first.pageNumber, 2);
      },
    );
  });
}
