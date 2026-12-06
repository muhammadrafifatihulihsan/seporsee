import { randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import { inTransaction } from '../../postgres/transaction.ts';
import type { AssistantProvider } from './provider.ts';
import {
  type AssistantMode,
  buildCatalogComparison,
  readAssistantAccountContext,
  readJournalPatterns,
  readOwnedReferenceContext,
  searchAuthorizedKnowledge,
} from './tools.ts';
import { type AssistantStructuredResponse, validateAssistantOutput } from './validator.ts';

interface ConversationRow {
  readonly conversationId: string;
  readonly mode: AssistantMode;
  readonly title: string | null;
  readonly scanId: string | null;
  readonly scanRevision: number | null;
  readonly journalEntryId: string | null;
  readonly createdAt: Date;
  readonly updatedAt: Date;
}

interface MessageRow {
  readonly messageId: string;
  readonly role: 'user' | 'assistant';
  readonly mode: AssistantMode;
  readonly content: string;
  readonly structured: AssistantStructuredResponse | null;
  readonly createdAt: Date;
}

const conversationFields = `id AS "conversationId", mode, title, scan_id AS "scanId",
  scan_revision AS "scanRevision", journal_entry_id AS "journalEntryId",
  created_at AS "createdAt", updated_at AS "updatedAt"`;

function mapConversation(row: ConversationRow) {
  return {
    ...row,
    createdAt: row.createdAt.toISOString(),
    updatedAt: row.updatedAt.toISOString(),
  };
}

function mapMessage(row: MessageRow) {
  return {
    ...row,
    createdAt: row.createdAt.toISOString(),
  };
}

export async function createConversation(
  pool: Pool,
  accountId: string,
  input: {
    readonly mode: AssistantMode;
    readonly title?: string | undefined;
    readonly scanId?: string | undefined;
    readonly scanRevision?: number | undefined;
    readonly journalEntryId?: string | undefined;
  },
) {
  const ref = await readOwnedReferenceContext(pool, accountId, input);
  if (!ref.ok) return { status: 404 } as const;

  const conversationId = randomUUID();
  const title = input.title?.trim() || ref.context?.title || null;
  const { rows } = await pool.query<ConversationRow>(
    `INSERT INTO seporsee.assistant_conversations
       (id, account_id, mode, title, scan_id, scan_revision, journal_entry_id)
     VALUES ($1, $2, $3, $4, $5, $6, $7)
     RETURNING ${conversationFields}`,
    [
      conversationId,
      accountId,
      input.mode,
      title,
      input.scanId ?? null,
      input.scanRevision ?? null,
      input.journalEntryId ?? null,
    ],
  );
  const row = rows[0];
  if (!row) throw new Error('Conversation insert returned no row');
  return { status: 201, conversation: mapConversation(row) } as const;
}

export async function listConversations(pool: Pool, accountId: string, limit: number) {
  const { rows } = await pool.query<ConversationRow>(
    `SELECT ${conversationFields} FROM seporsee.assistant_conversations
     WHERE account_id = $1 ORDER BY updated_at DESC, id DESC LIMIT $2`,
    [accountId, limit],
  );
  return { conversations: rows.map(mapConversation) };
}

export async function getConversation(pool: Pool, accountId: string, conversationId: string) {
  const conv = await pool.query<ConversationRow>(
    `SELECT ${conversationFields} FROM seporsee.assistant_conversations
     WHERE account_id = $1 AND id = $2`,
    [accountId, conversationId],
  );
  const row = conv.rows[0];
  if (!row) return undefined;
  const [messages, proposals] = await Promise.all([
    pool.query<MessageRow>(
      `SELECT id AS "messageId", role, mode, content,
         structured_response AS structured, created_at AS "createdAt"
       FROM seporsee.assistant_messages
       WHERE conversation_id = $1 ORDER BY created_at ASC, id ASC`,
      [conversationId],
    ),
    pool.query<{
      proposalId: string;
      preferenceKey: string;
      proposedValue: string;
      reason: string;
      status: 'pending' | 'confirmed' | 'dismissed';
    }>(
      `SELECT id AS "proposalId", preference_key AS "preferenceKey",
         proposed_value AS "proposedValue", reason, status
       FROM seporsee.assistant_preference_proposals
       WHERE account_id = $1 AND conversation_id = $2 ORDER BY created_at DESC`,
      [accountId, conversationId],
    ),
  ]);
  return {
    conversation: mapConversation(row),
    messages: messages.rows.map(mapMessage),
    preferenceProposals: proposals.rows,
  };
}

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
  },
  provider: AssistantProvider,
) {
  const existing = await pool.query<ConversationRow>(
    `SELECT ${conversationFields} FROM seporsee.assistant_conversations
     WHERE account_id = $1 AND id = $2`,
    [accountId, conversationId],
  );
  const conversation = existing.rows[0];
  if (!conversation) return { status: 404 } as const;

  const refInput = {
    scanId: input.scanId ?? conversation.scanId,
    scanRevision: input.scanRevision ?? conversation.scanRevision,
    journalEntryId: input.journalEntryId ?? conversation.journalEntryId,
  };
  const ref = await readOwnedReferenceContext(pool, accountId, refInput);
  if (!ref.ok) return { status: 404 } as const;

  const [account, journalPattern, comparison, knowledge] = await Promise.all([
    readAssistantAccountContext(pool, accountId),
    readJournalPatterns(pool, accountId),
    input.mode === 'comparison'
      ? buildCatalogComparison(pool, input.message)
      : Promise.resolve({ table: null, allergens: [] as readonly string[], citations: [] }),
    searchAuthorizedKnowledge(pool, input.message),
  ]);

  const authorizedCitations = [...comparison.citations, ...knowledge.citations];
  const { output: raw, meta } = await provider({
    mode: input.mode,
    message: input.message.trim(),
    account,
    reference: ref.context,
    comparisonTable: comparison.table,
    journalPattern,
    citations: authorizedCitations,
  });

  const validated = validateAssistantOutput({
    userMessage: input.message.trim(),
    raw,
    authorizedCitations,
    comparisonTable: comparison.table,
    foodAllergens: [...new Set([...comparison.allergens, ...(ref.context?.allergens ?? [])])],
    userAllergens: account.reportedAllergens,
    journalPatternNote: journalPattern.summary,
  });

  return inTransaction(pool, async (client) => {
    const userMsgId = randomUUID();
    const assistantMsgId = randomUUID();
    const userRow = await client.query<MessageRow>(
      `INSERT INTO seporsee.assistant_messages (id, conversation_id, role, mode, content)
       VALUES ($1, $2, 'user', $3, $4)
       RETURNING id AS "messageId", role, mode, content, structured_response AS structured,
         created_at AS "createdAt"`,
      [userMsgId, conversationId, input.mode, input.message.trim()],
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
      proposal = {
        proposalId,
        preferenceKey: validated.detectedPreference.preferenceKey,
        proposedValue: validated.detectedPreference.proposedValue,
        reason: validated.detectedPreference.reason,
        status: 'pending',
      };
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
        assistantMsgId,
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
  if (row) {
    return {
      status: 200,
      proposal: { ...row, resolvedAt: row.resolvedAt.toISOString() },
    } as const;
  }
  const exists = await pool.query(
    `SELECT 1 FROM seporsee.assistant_preference_proposals
     WHERE account_id = $1 AND conversation_id = $2 AND id = $3`,
    [accountId, conversationId, proposalId],
  );
  return exists.rowCount === 1 ? ({ status: 409 } as const) : ({ status: 404 } as const);
}
