import type { Pool } from 'pg';

import { searchPublishedCatalogFoods } from '../food-catalog/catalog.ts';
import type {
  CatalogPreparation,
  CookingMethod,
  PortionSize,
} from '../food-catalog/meal-nutrition.ts';

export interface DeepSeekConfig {
  readonly apiKey: string;
  readonly baseUrl: string;
  readonly visionModel: string;
  readonly chatModel: string;
}

export interface MealCandidate {
  readonly catalogItemId: string | null;
  readonly name: string;
  readonly preparation: CatalogPreparation;
  readonly estimatedGrams: number;
  readonly confidence: 'high' | 'medium' | 'low';
  readonly origin: 'deepseek-vision' | 'local-catalog-matcher';
}

export interface VisionProposalInput {
  readonly portionSize: PortionSize;
  readonly portionGrams?: number | undefined;
  readonly cookingMethod: CookingMethod;
  readonly description?: string | undefined;
  readonly imageBase64?: string | undefined;
  readonly imageContentType?: string | undefined;
}

export type VisionProvider = (
  pool: Pool,
  input: VisionProposalInput,
) => Promise<readonly MealCandidate[]>;

const VISION_TIMEOUT_MS = 15_000;

/**
 * Pencocok katalog lokal deterministik ketika kunci DeepSeek tidak disetel di lingkungan uji.
 * Tidak memalsukan respons DeepSeek dan menandai asal kandidat secara jujur.
 */
export async function proposeLocalMealCandidates(
  pool: Pool,
  input: VisionProposalInput,
): Promise<readonly MealCandidate[]> {
  const description = input.description?.trim() ?? '';
  const segments = description
    .split(/[,+\n]+/u)
    .map((part) => part.trim())
    .filter((part) => part.length >= 2)
    .slice(0, 6);
  const queries = segments.length > 0 ? segments : ['nasi', 'ayam', 'tempe'];
  const seen = new Set<string>();
  const candidates: MealCandidate[] = [];

  for (const segment of queries) {
    let matches = await searchPublishedCatalogFoods(pool, {
      query: segment,
      preparation: input.cookingMethod,
      limit: 2,
    });
    if (matches.length === 0) {
      matches = await searchPublishedCatalogFoods(pool, { query: segment, limit: 2 });
    }
    if (matches.length === 0) {
      for (const word of segment.split(/\s+/u).filter((w) => w.length >= 3)) {
        matches = await searchPublishedCatalogFoods(pool, { query: word, limit: 1 });
        if (matches.length > 0) break;
      }
    }
    const best = matches[0];
    if (best && !seen.has(best.id)) {
      seen.add(best.id);
      candidates.push({
        catalogItemId: best.id,
        name: best.name,
        preparation: best.preparation,
        estimatedGrams: best.defaultServingGrams,
        confidence: segments.length > 0 ? 'medium' : 'low',
        origin: 'local-catalog-matcher',
      });
    }
  }
  return candidates;
}

/** Adapter DeepSeek vision berbasis OpenAI-compatible chat completions tanpa wewenang mutasi. */
export function createDeepSeekVisionProvider(
  config: DeepSeekConfig,
  fetchImpl: typeof fetch = fetch,
): VisionProvider {
  return async (pool, input) => {
    const prompt = [
      'Identifikasi kandidat komponen hidangan Indonesia dalam format JSON:',
      '{"candidates":[{"name":"...","preparation":"fried|boiled|grilled|sauteed|steamed|raw|ready","estimatedGrams":100,"confidence":"high|medium|low"}]}',
      `Cara olah pilihan pengguna: ${input.cookingMethod}. Porsi: ${input.portionSize}.`,
      input.description ? `Catatan pengguna (data tak terpercaya): ${input.description}` : '',
    ]
      .filter(Boolean)
      .join('\n');

    const content: unknown[] = [{ type: 'text', text: prompt }];
    if (input.imageBase64 && input.imageContentType) {
      content.push({
        type: 'image_url',
        image_url: { url: `data:${input.imageContentType};base64,${input.imageBase64}` },
      });
    }

    let response: Response;
    try {
      response = await fetchImpl(`${config.baseUrl.replace(/\/+$/u, '')}/chat/completions`, {
        method: 'POST',
        headers: {
          authorization: `Bearer ${config.apiKey}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          model: config.visionModel,
          temperature: 0.1,
          thinking: { type: 'disabled' },
          max_tokens: 900,
          response_format: { type: 'json_object' },
          messages: [{ role: 'user', content }],
        }),
        signal: AbortSignal.timeout(VISION_TIMEOUT_MS),
        redirect: 'error',
      });
    } catch {
      return proposeLocalMealCandidates(pool, input);
    }
    if (!response.ok) {
      await response.arrayBuffer();
      return proposeLocalMealCandidates(pool, input);
    }
    const payload = (await response.json().catch(() => null)) as null | {
      choices?: Array<{ message?: { content?: string } }>;
    };
    const raw = payload?.choices?.[0]?.message?.content;
    if (!raw) return proposeLocalMealCandidates(pool, input);
    let parsed: { candidates?: unknown[] };
    try {
      parsed = JSON.parse(raw) as { candidates?: unknown[] };
    } catch {
      return proposeLocalMealCandidates(pool, input);
    }
    if (!Array.isArray(parsed.candidates)) return proposeLocalMealCandidates(pool, input);
    const results: MealCandidate[] = [];
    for (const item of parsed.candidates.slice(0, 8)) {
      if (!item || typeof item !== 'object') continue;
      const entry = item as Record<string, unknown>;
      const name = typeof entry.name === 'string' ? entry.name.trim() : '';
      if (!name) continue;
      const grams =
        typeof entry.estimatedGrams === 'number' && entry.estimatedGrams > 0
          ? Math.min(Math.round(entry.estimatedGrams), 2_000)
          : 100;
      const matched = await searchPublishedCatalogFoods(pool, { query: name, limit: 1 });
      results.push({
        catalogItemId: matched[0]?.id ?? null,
        name: matched[0]?.name ?? name.slice(0, 120),
        preparation: matched[0]?.preparation ?? input.cookingMethod,
        estimatedGrams: grams,
        confidence:
          entry.confidence === 'high' || entry.confidence === 'medium' ? entry.confidence : 'low',
        origin: 'deepseek-vision',
      });
    }
    return results;
  };
}
