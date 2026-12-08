import type { DeepSeekConfig } from '../scans/vision-provider.ts';
import type {
  AccountAssistantContext,
  AssistantMode,
  AuthorizedCitation,
  ComparisonTable,
  JournalPatternObservation,
  OwnedReferenceContext,
} from './tools.ts';
import type { RawProviderOutput } from './validator.ts';

export interface AssistantProviderInput {
  readonly mode: AssistantMode;
  readonly message: string;
  readonly recentHistory?: readonly {
    readonly role: 'user' | 'assistant';
    readonly content: string;
  }[];
  readonly account: AccountAssistantContext;
  readonly reference: OwnedReferenceContext | null;
  readonly comparisonTable: ComparisonTable | null;
  readonly journalPattern: JournalPatternObservation;
  readonly citations: readonly AuthorizedCitation[];
}

export interface AssistantProviderMeta {
  readonly provider: 'deepseek-chat' | 'local-grounded';
  readonly model: string;
  readonly latencyMs: number;
  readonly promptTokens: number | null;
  readonly completionTokens: number | null;
  readonly cacheHitTokens: number | null;
}

export type AssistantProvider = (
  input: AssistantProviderInput,
) => Promise<{ readonly output: RawProviderOutput; readonly meta: AssistantProviderMeta }>;

const CHAT_TIMEOUT_MS = 15_000;

/**
 * Orkestrator lokal deterministik berbasis data katalog, jurnal, dan potongan RAG terbit
 * untuk pengujian lokal/CI tanpa kunci DeepSeek.
 */
export async function runGroundedLocalAssistant(
  input: AssistantProviderInput,
): Promise<{ readonly output: RawProviderOutput; readonly meta: AssistantProviderMeta }> {
  const started = Date.now();
  const parts: string[] = [];

  if (input.comparisonTable) {
    const { leftLabel, rightLabel, basisLabel, rows } = input.comparisonTable;
    const energy = rows[0];
    const protein = rows[1];
    const fat = rows[2];
    parts.push(
      `Perkiraan perbandingan ${leftLabel} vs ${rightLabel} (${basisLabel}): energi ${energy?.leftValue} vs ${energy?.rightValue} kkal, protein ${protein?.leftValue} vs ${protein?.rightValue} g, lemak ${fat?.leftValue} vs ${fat?.rightValue} g.`,
    );
  } else if (input.mode === 'comparison') {
    parts.push(
      'Belum ditemukan dua makanan yang dapat disejajarkan pada katalog terkurasi. Sebutkan dua nama makanan dan cara olahnya agar satuannya sebanding.',
    );
  }

  if (input.reference) {
    const ref = input.reference;
    parts.push(
      `Mengacu pada ${ref.title} (${ref.portionSummary || 'porsi tercatat'}): perkiraan energi ${ref.energyKcal ?? 'belum tersedia'} kkal, karbohidrat ${ref.carbohydrateG ?? '-'} g, protein ${ref.proteinG ?? '-'} g, lemak ${ref.fatG ?? '-'} g.${ref.mediaExpired ? ' Foto server sudah kedaluwarsa, namun data gizi tetap dapat dianalisis.' : ''}`,
    );
  }

  const knowledgeCitations = input.citations.filter((c) => c.kind === 'knowledge');
  if (knowledgeCitations.length > 0) {
    const first = knowledgeCitations[0];
    if (first) {
      parts.push(`Berdasarkan ${first.title} (hlm. ${first.pageNumber ?? '-'}): ${first.excerpt}`);
    }
  }

  if (input.journalPattern.hasSufficientEvidence && input.journalPattern.summary) {
    parts.push(input.journalPattern.summary);
  }

  if (parts.length === 0) {
    parts.push(
      input.account.explanationStyle === 'detailed'
        ? 'Ceritakan nama makanan, cara pengolahan, atau topik gizi yang ingin Anda pahami lebih rinci agar saya dapat merujuk katalog dan sumber gizi terkurasi.'
        : 'Tanyakan kandungan gizi, perbandingan dua makanan, atau topik dari referensi gizi resmi untuk penjelasan singkat.',
    );
  }

  return {
    output: {
      summary: parts.join(' '),
      citedKeys: input.citations.map((item) => item.citationKey),
    },
    meta: {
      provider: 'local-grounded',
      model: 'deterministic-grounded-v1',
      latencyMs: Date.now() - started,
      promptTokens: null,
      completionTokens: null,
      cacheHitTokens: null,
    },
  };
}

const DEEPSEEK_SYSTEM_PROMPT =
  'Anda adalah Asisten Gizi AI seporsee berbahasa Indonesia alami. Jawab hanya berdasarkan fakta konteks yang diberikan. Jangan mengarang angka gizi atau sitasi. Jangan pernah mengubah atau menghapus data jurnal pengguna. Kembalikan JSON: {"summary":"...","citedKeys":["..."]}.';

/** Adapter DeepSeek Chat dengan batas waktu ketat, metrik token/cache, fallback aman, dan keluaran JSON terstruktur. */
export function createDeepSeekAssistantProvider(
  config: DeepSeekConfig,
  fetchImpl: typeof fetch = fetch,
): AssistantProvider {
  return async (input) => {
    const started = Date.now();
    const contextBlock = JSON.stringify({
      mode: input.mode,
      explanationStyle: input.account.explanationStyle,
      allergens: input.account.reportedAllergens,
      confirmedPreferences: input.account.confirmedPreferences,
      reference: input.reference,
      comparisonTable: input.comparisonTable,
      journalPattern: input.journalPattern.summary,
      authorizedCitations: input.citations.map((c) => ({
        citationKey: c.citationKey,
        title: c.title,
        pageNumber: c.pageNumber,
        excerpt: c.excerpt,
      })),
    });
    const historyTurns = (input.recentHistory ?? []).map((turn) => ({
      role: turn.role,
      content: turn.content.slice(0, 600),
    }));

    let response: Response;
    try {
      response = await fetchImpl(`${config.baseUrl.replace(/\/+$/u, '')}/chat/completions`, {
        method: 'POST',
        headers: {
          authorization: `Bearer ${config.apiKey}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          model: config.chatModel,
          temperature: 0.2,
          response_format: { type: 'json_object' },
          messages: [
            { role: 'system', content: DEEPSEEK_SYSTEM_PROMPT },
            ...historyTurns,
            {
              role: 'user',
              content: `Konteks terverifikasi:\n${contextBlock}\n\nPertanyaan pengguna:\n${input.message}`,
            },
          ],
        }),
        signal: AbortSignal.timeout(CHAT_TIMEOUT_MS),
      });
    } catch {
      return runGroundedLocalAssistant(input);
    }
    if (!response.ok) {
      await response.arrayBuffer();
      return runGroundedLocalAssistant(input);
    }
    const payload = (await response.json()) as {
      choices?: Array<{ message?: { content?: string } }>;
      usage?: {
        prompt_tokens?: number;
        completion_tokens?: number;
        prompt_cache_hit_tokens?: number;
      };
    };
    const rawContent = payload.choices?.[0]?.message?.content ?? '';
    let parsed: { summary?: unknown; citedKeys?: unknown } = {};
    try {
      parsed = JSON.parse(rawContent) as { summary?: unknown; citedKeys?: unknown };
    } catch {
      parsed = { summary: rawContent };
    }
    const summary =
      typeof parsed.summary === 'string' && parsed.summary.trim()
        ? parsed.summary.trim()
        : (await runGroundedLocalAssistant(input)).output.summary;
    const citedKeys = Array.isArray(parsed.citedKeys)
      ? parsed.citedKeys.filter((k): k is string => typeof k === 'string')
      : [];
    return {
      output: { summary, citedKeys },
      meta: {
        provider: 'deepseek-chat',
        model: config.chatModel,
        latencyMs: Date.now() - started,
        promptTokens: payload.usage?.prompt_tokens ?? null,
        completionTokens: payload.usage?.completion_tokens ?? null,
        cacheHitTokens: payload.usage?.prompt_cache_hit_tokens ?? null,
      },
    };
  };
}
