import { randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import type { AssistantTurn } from './provider.ts';
import { type AssistantMode, readOwnedReferenceContext } from './tools.ts';
import type { AssistantStructuredResponse } from './validator.ts';

export interface ConversationRow {
  readonly conversationId: string;
  readonly mode: AssistantMode;
  readonly title: string | null;
  readonly scanId: string | null;
  readonly scanRevision: number | null;
  readonly journalEntryId: string | null;
  readonly createdAt: Date;
  readonly updatedAt: Date;
}

export interface MessageRow {
  readonly messageId: string;
  readonly role: 'user' | 'assistant';
  readonly mode: AssistantMode;
  readonly content: string;
  readonly structured: AssistantStructuredResponse | null;
  readonly createdAt: Date;
}

export const conversationFields = `id AS "conversationId", mode, title, scan_id AS "scanId",
  scan_revision AS "scanRevision", journal_entry_id AS "journalEntryId",
  created_at AS "createdAt", updated_at AS "updatedAt"`;

export function mapConversation(row: ConversationRow) {
  return {
    ...row,
    createdAt: row.createdAt.toISOString(),
    updatedAt: row.updatedAt.toISOString(),
  };
}

export function mapMessage(row: MessageRow) {
  return { ...row, createdAt: row.createdAt.toISOString() };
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

/** Mempertahankan topik awal dan giliran terbaru, termasuk pesan lama dengan waktu simpan sama. */
export async function readAssistantTurns(pool: Pool, conversationId: string) {
  const { rows } = await pool.query<AssistantTurn>(
    `SELECT role, content FROM (
       (SELECT id, role, content, created_at FROM seporsee.assistant_messages
        WHERE conversation_id = $1 ORDER BY created_at ASC, role DESC, id ASC LIMIT 2)
       UNION
       (SELECT id, role, content, created_at FROM seporsee.assistant_messages
        WHERE conversation_id = $1 ORDER BY created_at DESC, role ASC, id DESC LIMIT 16)
     ) AS context_messages
     ORDER BY created_at ASC, role DESC, id ASC`,
    [conversationId],
  );
  return rows;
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
       WHERE conversation_id = $1 ORDER BY created_at ASC, role DESC, id ASC`,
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

/** Menghapus percakapan milik akun beserta pesan dan usulan preferensinya. */
export async function deleteConversation(pool: Pool, accountId: string, conversationId: string) {
  const deleted = await pool.query(
    'DELETE FROM seporsee.assistant_conversations WHERE account_id = $1 AND id = $2',
    [accountId, conversationId],
  );
  return deleted.rowCount === 1 ? ({ status: 204 } as const) : ({ status: 404 } as const);
}
