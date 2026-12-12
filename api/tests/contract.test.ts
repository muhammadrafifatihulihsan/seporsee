import assert from 'node:assert/strict';
import test from 'node:test';

import SwaggerParser from '@apidevtools/swagger-parser';
import type { FastifyInstance } from 'fastify';

import { createApiServer } from '../src/app.ts';
import { loadApiConfig } from '../src/config/env.ts';

const cases = [
  { method: 'GET', url: '/', operationId: 'getRoot', statusCode: 200 },
  { method: 'GET', url: '/health', operationId: 'getHealth', statusCode: 200 },
  { method: 'GET', url: '/ready', operationId: 'getReadiness', statusCode: 200 },
  { method: 'GET', url: '/v1/legal/current', operationId: 'getLegalVersions', statusCode: 503 },
  { method: 'POST', url: '/v1/auth/register', operationId: 'registerEmail', statusCode: 400 },
  { method: 'POST', url: '/v1/auth/email/verify', operationId: 'verifyEmail', statusCode: 400 },
  { method: 'POST', url: '/v1/auth/email/resend', operationId: 'resendEmailCode', statusCode: 400 },
  { method: 'POST', url: '/v1/auth/refresh', operationId: 'refreshSession', statusCode: 400 },
  { method: 'POST', url: '/v1/auth/logout', operationId: 'logout', statusCode: 401 },
  { method: 'POST', url: '/v1/auth/login', operationId: 'signInPassword', statusCode: 400 },
  {
    method: 'POST',
    url: '/v1/auth/password/reset-requests',
    operationId: 'requestPasswordReset',
    statusCode: 400,
  },
  {
    method: 'POST',
    url: '/v1/auth/password/resets',
    operationId: 'confirmPasswordReset',
    statusCode: 400,
  },
  { method: 'GET', url: '/v1/me', operationId: 'getCurrentAccount', statusCode: 401 },
  { method: 'PATCH', url: '/v1/me/profile', operationId: 'updateProfile', statusCode: 400 },
  { method: 'PATCH', url: '/v1/me/preferences', operationId: 'updatePreferences', statusCode: 400 },
  { method: 'POST', url: '/v1/scans', operationId: 'createScan', statusCode: 400 },
  {
    method: 'POST',
    url: '/v1/scans/label-analysis',
    operationId: 'analyzeLabelPhoto',
    statusCode: 400,
  },
  { method: 'POST', url: '/v1/journal-entries', operationId: 'addJournalEntry', statusCode: 400 },
  { method: 'GET', url: '/v1/journal-entries', operationId: 'listJournalEntries', statusCode: 401 },
  {
    method: 'GET',
    url: '/v1/journal-entries/{id}',
    operationId: 'getJournalEntry',
    statusCode: 401,
  },
  { method: 'GET', url: '/v1/home', operationId: 'getHome', statusCode: 401 },
  {
    method: 'PATCH',
    url: '/v1/journal-entries/{id}',
    operationId: 'updateJournalEntry',
    statusCode: 400,
  },
  {
    method: 'POST',
    url: '/v1/journal-entries/{id}/removals',
    operationId: 'removeJournalEntry',
    statusCode: 400,
  },
  {
    method: 'POST',
    url: '/v1/journal-entries/{id}/restorations',
    operationId: 'restoreJournalEntry',
    statusCode: 400,
  },
  { method: 'GET', url: '/v1/scans/{id}', operationId: 'getScan', statusCode: 401 },
  {
    method: 'POST',
    url: '/v1/scans/{id}/confirmations',
    operationId: 'confirmScan',
    statusCode: 400,
  },
  {
    method: 'PATCH',
    url: '/v1/auth/email/address',
    operationId: 'changePendingEmail',
    statusCode: 400,
  },
  {
    method: 'GET',
    url: '/v1/journal-entries/sync',
    operationId: 'syncJournalEntries',
    statusCode: 401,
  },
  {
    method: 'DELETE',
    url: '/v1/journal-entries/{id}',
    operationId: 'deleteJournalEntry',
    statusCode: 400,
  },
  {
    method: 'GET',
    url: '/v1/me/data-summary',
    operationId: 'getAccountDataSummary',
    statusCode: 401,
  },
  {
    method: 'POST',
    url: '/v1/me/deletions',
    operationId: 'requestAccountDeletion',
    statusCode: 400,
  },
  {
    method: 'GET',
    url: '/v1/me/deletions/status',
    operationId: 'getAccountDeletionStatus',
    statusCode: 400,
  },
  { method: 'POST', url: '/v1/media/uploads', operationId: 'uploadMedia', statusCode: 400 },
  {
    method: 'GET',
    url: '/v1/media/{id}/content',
    operationId: 'getMediaContent',
    statusCode: 401,
  },
  {
    method: 'DELETE',
    url: '/v1/journal-entries/{id}/media',
    operationId: 'deleteJournalMedia',
    statusCode: 401,
  },
  {
    method: 'POST',
    url: '/v1/auth/google/challenges',
    operationId: 'createGoogleChallenge',
    statusCode: 503,
  },
  { method: 'POST', url: '/v1/auth/google', operationId: 'signInWithGoogle', statusCode: 400 },
  {
    method: 'POST',
    url: '/v1/auth/google/link',
    operationId: 'linkGoogleAccount',
    statusCode: 400,
  },
  {
    method: 'GET',
    url: '/v1/catalog/foods',
    operationId: 'searchCatalogFoods',
    statusCode: 401,
  },
  {
    method: 'POST',
    url: '/v1/conversations',
    operationId: 'createConversation',
    statusCode: 400,
  },
  {
    method: 'GET',
    url: '/v1/conversations',
    operationId: 'listConversations',
    statusCode: 401,
  },
  {
    method: 'GET',
    url: '/v1/conversations/{id}',
    operationId: 'getConversation',
    statusCode: 401,
  },
  {
    method: 'POST',
    url: '/v1/conversations/{id}/messages',
    operationId: 'sendAssistantMessage',
    statusCode: 400,
  },
  {
    method: 'POST',
    url: '/v1/conversations/{id}/messages/stream',
    operationId: 'streamAssistantMessage',
    statusCode: 400,
  },
  {
    method: 'POST',
    url: '/v1/conversations/{id}/preference-proposals/{proposalId}/resolve',
    operationId: 'resolvePreferenceProposal',
    statusCode: 400,
  },
  {
    method: 'GET',
    url: '/v1/knowledge/documents',
    operationId: 'listKnowledgeDocuments',
    statusCode: 401,
  },
  {
    method: 'GET',
    url: '/v1/knowledge/search',
    operationId: 'searchKnowledge',
    statusCode: 400,
  },
  {
    method: 'POST',
    url: '/v1/internal/knowledge/versions/{id}/publish',
    operationId: 'publishKnowledgeVersionOp',
    statusCode: 400,
  },
  {
    method: 'POST',
    url: '/v1/internal/knowledge/versions/{id}/revoke',
    operationId: 'revokeKnowledgeVersionOp',
    statusCode: 400,
  },
  {
    method: 'GET',
    url: '/v1/me/media',
    operationId: 'listAccountMedia',
    statusCode: 401,
  },
  {
    method: 'DELETE',
    url: '/v1/me/media',
    operationId: 'deleteAllAccountMedia',
    statusCode: 401,
  },
  {
    method: 'DELETE',
    url: '/v1/conversations/{id}',
    operationId: 'deleteConversation',
    statusCode: 401,
  },
] as const;
const operations = new Map<string, (typeof cases)[number]>(
  cases.map((entry) => [`${entry.method} ${entry.url}`, entry]),
);

function createContractServer(): FastifyInstance {
  return createApiServer(loadApiConfig({ NODE_ENV: 'test', HOST: '0.0.0.0' }), async () => true);
}

async function verifyOperationCoverage(server: FastifyInstance): Promise<void> {
  const registered = new Set<string>();
  server.addHook('onRoute', ({ method, url }) => {
    for (const verb of [method].flat()) {
      registered.add(`${verb} ${url.replace(/:([A-Za-z0-9_]+)/gu, '{$1}')}`);
    }
  });
  await server.ready();
  const document = await SwaggerParser.validate(server.swagger(), {
    resolve: { external: false },
  });
  const documented = new Map<string, string>();
  for (const [path, definition] of Object.entries(document.paths ?? {})) {
    for (const [verb, operation] of Object.entries(definition ?? {})) {
      if (
        operation !== null &&
        typeof operation === 'object' &&
        'operationId' in operation &&
        typeof operation.operationId === 'string'
      ) {
        documented.set(`${verb.toUpperCase()} ${path}`, operation.operationId);
      }
    }
  }

  assert.equal(
    new Set(documented.values()).size,
    documented.size,
    'OpenAPI operation IDs must be unique',
  );
  for (const route of registered) {
    assert.ok(documented.has(route), `Missing OpenAPI operation: ${route}`);
    assert.ok(operations.has(route), `Missing automated operation case: ${route}`);
  }
  assert.deepEqual(new Set(documented.keys()), registered);
  assert.deepEqual(new Set(operations.keys()), registered);
  for (const [route, expectation] of operations) {
    assert.equal(documented.get(route), expectation.operationId, route);
    const response = await server.inject({
      method: expectation.method,
      url: expectation.url.replace('{id}', '66b03be8-340a-4b83-86f3-af4f802121ac'),
    });
    assert.equal(response.statusCode, expectation.statusCode, route);
  }
}

test('OpenAPI valid dan setiap operasi terdaftar mempunyai kasus HTTP', async (t) => {
  const server = createContractServer();
  t.after(() => server.close());
  await verifyOperationCoverage(server);
  const swagger = server.swagger() as {
    paths?: Record<
      string,
      Record<
        string,
        {
          security?: Array<Record<string, string[]>>;
          responses?: Record<
            string,
            { content?: Record<string, { schema?: { required?: string[] } }> }
          >;
        }
      >
    >;
  };
  const meRequired =
    swagger.paths?.['/v1/me']?.get?.responses?.['200']?.content?.['application/json']?.schema
      ?.required ?? [];
  assert.ok(meRequired.includes('hasPassword'));
  assert.ok(meRequired.includes('googleLinked'));
  assert.deepEqual(
    swagger.paths?.['/v1/internal/knowledge/versions/{id}/publish']?.post?.security,
    [{ operatorToken: [] }],
  );
  assert.deepEqual(swagger.paths?.['/v1/internal/knowledge/versions/{id}/revoke']?.post?.security, [
    { operatorToken: [] },
  ]);
});

test('pemeriksaan gagal jika rute terdaftar tidak punya operasi OpenAPI', async (t) => {
  const server = createContractServer();
  t.after(() => server.close());
  server.register(async (routes) => {
    routes.get('/fixture-undocumented', { schema: { hide: true } }, async () => ({}));
  });
  await assert.rejects(verifyOperationCoverage(server), /Missing OpenAPI operation/u);
});

test('pemeriksaan gagal jika operasi baru tidak punya kasus HTTP', async (t) => {
  const server = createContractServer();
  t.after(() => server.close());
  server.register(async (routes) => {
    routes.get(
      '/fixture-untested',
      { schema: { operationId: 'fixtureUntested' } },
      async () => ({}),
    );
  });
  await assert.rejects(verifyOperationCoverage(server), /Missing automated operation case/u);
});
