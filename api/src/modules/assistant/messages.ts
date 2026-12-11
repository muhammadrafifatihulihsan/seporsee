import { randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { inTransaction } from '../../postgres/transaction.ts';
import { readMediaContent } from '../media/media.ts';
import {
  type ConversationRow,
  conversationFields,
  type MessageRow,
  mapMessage,
} from './conversations.ts';
import type { AssistantProvider, AssistantProviderInput } from './provider.ts';
import {
  type AssistantMode,
  buildCatalogComparison,
  readAssistantAccountContext,
  readJournalPatterns,
  readOwnedReferenceContext,
  searchAuthorizedKnowledge,
} from './tools.ts';
import { type AssistantStructuredResponse, validateAssistantOutput } from './validator.ts';

/**
 * Memproses satu giliran konsultasi/perbandingan Asisten Gizi AI: mengumpulkan konteks baca-saja milik pemilik,
 * memanggil penyedia AI, memvalidasi sitasi/alergi/larangan mutasi, lalu menyimpan pesan & usulan preferensi atomik.
 */
export async function sendAssistantMessage(
  pool: Pool,
  accountId: string,
  conversationId: string,
  input: {
    readonly mode: AssistantMode;
    readonly message: string;
    readonly scanId?: string | undefined;
    readonly scanRevision?: number | undefined;
    readonly journalEntryId?: string | undefined;
    readonly photos?: readonly { readonly mediaId: string; readonly kind: 'meal' | 'product' }[];
  },
  provider: AssistantProvider,
  storage?: ObjectStorage,
) {
  const existing = await pool.query<ConversationRow>(
    `SELECT ${conversationFields} FROM seporsee.assistant_conversations
     WHERE account_id = $1 AND id = $2`,
    [accountId, conversationId],
  );
  const conversation = existing.rows[0];
  if (!conversation) return { status: 404 } as const;

  let photoComparison: AssistantProviderInput['photoComparison'];
  if (input.photos) {
    const [left, right] = input.photos;
    if (
      input.mode !== 'comparison' ||
      input.photos.length !== 2 ||
      !left ||
      !right ||
      left.mediaId === right.mediaId ||
      left.kind !== right.kind
    ) {
      return { status: 400 } as const;
    }
    if (!storage) return { status: 503 } as const;
    const photos = await Promise.all([
      readMediaContent(pool, storage, accountId, left.mediaId, 'scan_draft'),
      readMediaContent(pool, storage, accountId, right.mediaId, 'scan_draft'),
    ]);
    const [first, second] = photos;
    if (first.status !== 200 || second.status !== 200) return { status: 404 } as const;
    photoComparison = {
      kind: left.kind,
      imageUrls: [first, second].map(
        (photo) => `data:${photo.contentType};base64,${photo.body.toString('base64')}`,
      ),
    };
  }

  const ref = photoComparison
    ? { ok: true, context: null }
    : await readOwnedReferenceContext(pool, accountId, {
        scanId: input.scanId ?? conversation.scanId,
        scanRevision: input.scanRevision ?? conversation.scanRevision,
        journalEntryId: input.journalEntryId ?? conversation.journalEntryId,
      });
  if (!ref.ok) return { status: 404 } as const;

  const [account, journalPattern, comparison, knowledge, historyRes] = await Promise.all([
    readAssistantAccountContext(pool, accountId),
    readJournalPatterns(pool, accountId),
    input.mode === 'comparison' && !photoComparison
      ? buildCatalogComparison(pool, input.message)
      : Promise.resolve({ table: null, allergens: [] as readonly string[], citations: [] }),
    searchAuthorizedKnowledge(pool, input.message),
    pool.query<{ role: 'user' | 'assistant'; content: string }>(
      `SELECT role, content FROM seporsee.assistant_messages
       WHERE conversation_id = $1 ORDER BY created_at DESC LIMIT 6`,
      [conversationId],
    ),
  ]);

  const authorizedCitations = [...comparison.citations, ...knowledge.citations];
  const {
    output: raw,
    meta,
    webCitations,
  } = await provider({
    mode: input.mode,
    message: input.message.trim(),
    recentHistory: historyRes.rows.reverse(),
    account,
    reference: ref.context,
    comparisonTable: comparison.table,
    journalPattern,
    citations: authorizedCitations,
    photoComparison,
  });

  const validated = validateAssistantOutput({
    userMessage: input.message.trim(),
    raw,
    authorizedCitations: [...authorizedCitations, ...(webCitations ?? [])],
    comparisonTable: comparison.table,
    foodAllergens: [...new Set([...comparison.allergens, ...(ref.context?.allergens ?? [])])],
    userAllergens: account.reportedAllergens,
    journalPatternNote: journalPattern.summary,
  });

  return inTransaction(pool, async (client) => {
    const userRow = await client.query<MessageRow>(
      `INSERT INTO seporsee.assistant_messages (id, conversation_id, role, mode, content)
       VALUES ($1, $2, 'user', $3, $4)
       RETURNING id AS "messageId", role, mode, content, structured_response AS structured,
         created_at AS "createdAt"`,
      [randomUUID(), conversationId, input.mode, input.message.trim()],
    );

    let proposal: AssistantStructuredResponse['preferenceProposal'] = null;
    if (validated.detectedPreference) {
      const proposalId = randomUUID();
      await client.query(
        `INSERT INTO seporsee.assistant_preference_proposals
           (id, account_id, conversation_id, preference_key, proposed_value, reason, status)
         VALUES ($1, $2, $3, $4, $5, $6, 'pending')`,
        [
          proposalId,
          accountId,
          conversationId,
          validated.detectedPreference.preferenceKey,
          validated.detectedPreference.proposedValue,
          validated.detectedPreference.reason,
        ],
      );
      proposal = { ...validated.detectedPreference, proposalId, status: 'pending' };
    }

    const structured: AssistantStructuredResponse = {
      summary: validated.summary,
      comparisonTable: validated.comparisonTable,
      allergyNotice: validated.allergyNotice,
      educationNotice: validated.educationNotice,
      citations: validated.citations,
      journalPatternNote: validated.journalPatternNote,
      preferenceProposal: proposal,
      mutationBlocked: validated.mutationBlocked,
    };

    const assistantRow = await client.query<MessageRow>(
      `INSERT INTO seporsee.assistant_messages
         (id, conversation_id, role, mode, content, structured_response, citations, provider_meta)
       VALUES ($1, $2, 'assistant', $3, $4, $5, $6, $7)
       RETURNING id AS "messageId", role, mode, content, structured_response AS structured,
         created_at AS "createdAt"`,
      [
        randomUUID(),
        conversationId,
        input.mode,
        structured.summary,
        structured,
        JSON.stringify(structured.citations),
        meta,
      ],
    );
    await client.query(
      'UPDATE seporsee.assistant_conversations SET updated_at = clock_timestamp() WHERE id = $1',
      [conversationId],
    );
    const u = userRow.rows[0];
    const a = assistantRow.rows[0];
    if (!u || !a) throw new Error('Assistant message insert returned no row');
    return {
      status: 201,
      exchange: { userMessage: mapMessage(u), assistantMessage: mapMessage(a) },
    } as const;
  });
}

/** Menyelesaikan usulan preferensi berstatus `pending` menjadi `confirmed` atau `dismissed` tepat satu kali. */
export async function resolvePreferenceProposal(
  pool: Pool,
  accountId: string,
  conversationId: string,
  proposalId: string,
  action: 'confirm' | 'dismiss',
) {
  const nextStatus = action === 'confirm' ? 'confirmed' : 'dismissed';
  const { rows } = await pool.query<{
    proposalId: string;
    preferenceKey: string;
    proposedValue: string;
    status: 'confirmed' | 'dismissed';
    resolvedAt: Date;
  }>(
    `UPDATE seporsee.assistant_preference_proposals
     SET status = $4, resolved_at = clock_timestamp()
     WHERE account_id = $1 AND conversation_id = $2 AND id = $3 AND status = 'pending'
     RETURNING id AS "proposalId", preference_key AS "preferenceKey",
       proposed_value AS "proposedValue", status, resolved_at AS "resolvedAt"`,
    [accountId, conversationId, proposalId, nextStatus],
  );
  const row = rows[0];
  if (row)
    return { status: 200, proposal: { ...row, resolvedAt: row.resolvedAt.toISOString() } } as const;
  const exists = await pool.query(
    `SELECT 1 FROM seporsee.assistant_preference_proposals
     WHERE account_id = $1 AND conversation_id = $2 AND id = $3`,
    [accountId, conversationId, proposalId],
  );
  return exists.rowCount === 1 ? ({ status: 409 } as const) : ({ status: 404 } as const);
}
