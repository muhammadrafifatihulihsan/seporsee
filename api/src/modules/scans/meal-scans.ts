import { randomUUID } from 'node:crypto';
import type { Pool } from 'pg';

import type { ObjectStorage } from '../../plugins/s3-storage.ts';
import { inTransaction } from '../../postgres/transaction.ts';
import { findPublishedCatalogItemsByIds } from '../food-catalog/catalog.ts';
import { calculateMealNutrition } from '../food-catalog/meal-nutrition.ts';
import {
  formatMealScan,
  type MealConfirmationInput,
  type MealDraftInput,
  type MealScanRow,
  type StoredMealPayload,
} from './meal-scan-types.ts';
import type { MealCandidate, VisionProvider, VisionReporter } from './vision-provider.ts';

export type { MealConfirmationInput, MealDraftInput };

async function loadDraftMediaImage(
  pool: Pool,
  accountId: string,
  mediaId: string,
  storage?: ObjectStorage,
) {
  const owned = await pool.query<{ object_key: string; content_type: string }>(
    `SELECT object_key, content_type FROM seporsee.media_objects
     WHERE id = $1 AND account_id = $2 AND state = 'active' AND deleted_at IS NULL
       AND expires_at > clock_timestamp()`,
    [mediaId, accountId],
  );
  const row = owned.rows[0];
  if (!row) return undefined;
  const object = storage ? await storage.get(row.object_key) : undefined;
  return {
    imageBase64: object?.body.toString('base64'),
    imageContentType: object ? row.content_type : undefined,
  };
}

export async function createMealScan(
  pool: Pool,
  accountId: string,
  input: MealDraftInput,
  visionProvider: VisionProvider,
  storage?: ObjectStorage,
  report?: VisionReporter,
) {
  if (input.portionSize === 'grams' && (!input.portionGrams || input.portionGrams <= 0)) {
    return { status: 400 } as const;
  }

  let imageBase64: string | undefined;
  let imageContentType: string | undefined;
  if (input.mediaId) {
    const loaded = await loadDraftMediaImage(pool, accountId, input.mediaId, storage);
    if (!loaded) return { status: 404 } as const;
    imageBase64 = loaded.imageBase64;
    imageContentType = loaded.imageContentType;
  }

  // Panggilan vision dilakukan di luar transaksi database agar koneksi tidak tertahan saat I/O.
  const candidates = await visionProvider(pool, {
    portionSize: input.portionSize,
    portionGrams: input.portionGrams,
    cookingMethod: input.cookingMethod,
    description: input.description,
    imageBase64,
    imageContentType,
    report,
  });
  const scanId = randomUUID();
  const names = candidates.slice(0, 3).map((item) => item.name);
  const title = names.join(' & ') || 'Hidangan Perlu Konfirmasi';
  const storedMeal: StoredMealPayload = {
    title,
    portionSize: input.portionSize,
    ...(input.portionGrams !== undefined ? { portionGrams: input.portionGrams } : {}),
    portionSummary: input.portionSize === 'grams' ? `${input.portionGrams} g` : input.portionSize,
    cookingMethod: input.cookingMethod,
    ...(input.description?.trim() ? { description: input.description.trim() } : {}),
    components: candidates.map((c) => ({
      ...(c.catalogItemId ? { catalogItemId: c.catalogItemId } : {}),
      customName: c.name,
      preparation: c.preparation,
      grams: c.estimatedGrams,
    })),
  };
  return inTransaction(pool, async (client) => {
    await client.query(
      "INSERT INTO seporsee.scans (id, account_id, kind, media_id) VALUES ($1, $2, 'meal', $3)",
      [scanId, accountId, input.mediaId ?? null],
    );
    await client.query(
      'INSERT INTO seporsee.scan_revisions (scan_id, revision, meal, candidates) VALUES ($1, 1, $2, $3)',
      [scanId, storedMeal, JSON.stringify(candidates)],
    );
    return {
      status: 201,
      scan: formatMealScan({
        scanId,
        revision: 1,
        mediaId: input.mediaId ?? null,
        meal: storedMeal,
        candidates,
        result: null,
      }),
    } as const;
  });
}

export async function getMealScan(
  pool: Pick<Pool, 'query'>,
  accountId: string,
  scanId: string,
  revision?: number,
) {
  const { rows } = await pool.query<MealScanRow>(
    `SELECT scan.id AS "scanId", revision.revision, scan.media_id AS "mediaId",
       revision.meal, revision.candidates, revision.result
     FROM seporsee.scans AS scan JOIN seporsee.scan_revisions AS revision
       ON scan.id = revision.scan_id
       AND revision.revision = COALESCE($3::integer, scan.current_revision)
     WHERE scan.account_id = $1 AND scan.id = $2 AND scan.kind = 'meal'`,
    [accountId, scanId, revision ?? null],
  );
  return rows[0] ? formatMealScan(rows[0]) : undefined;
}

/** Mengonfirmasi komponen/porsi hidangan dan menghitung gizi dari katalog tanpa memanggil vision lagi. */
export async function confirmMealScan(
  pool: Pool,
  accountId: string,
  scanId: string,
  expectedRevision: number,
  input: MealConfirmationInput,
) {
  if (input.portionSize === 'grams' && (!input.portionGrams || input.portionGrams <= 0)) {
    return { status: 400 } as const;
  }
  const catalogIds = input.components
    .map((component) => component.catalogItemId)
    .filter((id): id is string => Boolean(id));
  const catalogMap = await findPublishedCatalogItemsByIds(pool, catalogIds);
  for (const id of catalogIds) {
    if (!catalogMap.has(id)) return { status: 400 } as const;
  }

  const calculation = calculateMealNutrition({
    portionSize: input.portionSize,
    portionGrams: input.portionGrams,
    cookingMethod: input.cookingMethod,
    components: input.components.map((component) => ({
      grams: component.grams,
      catalog: component.catalogItemId ? catalogMap.get(component.catalogItemId) : undefined,
      customName: component.customName,
    })),
  });
  const storedMeal: StoredMealPayload = {
    title: input.title.trim(),
    portionSize: input.portionSize,
    ...(input.portionGrams !== undefined ? { portionGrams: input.portionGrams } : {}),
    portionSummary: calculation.portionSummary,
    cookingMethod: input.cookingMethod,
    ...(input.description?.trim() ? { description: input.description.trim() } : {}),
    components: input.components,
  };

  return inTransaction(pool, async (client) => {
    const update = await client.query<{ current_revision: number; media_id: string | null }>(
      `UPDATE seporsee.scans SET current_revision = current_revision + 1
       WHERE account_id = $1 AND id = $2 AND current_revision = $3 AND kind = 'meal'
       RETURNING current_revision, media_id`,
      [accountId, scanId, expectedRevision],
    );
    const updated = update.rows[0];
    if (!updated) {
      const current = await getMealScan(client, accountId, scanId);
      return current ? ({ status: 409 } as const) : ({ status: 404 } as const);
    }
    const prior = await client.query<{ candidates: readonly MealCandidate[] | null }>(
      'SELECT candidates FROM seporsee.scan_revisions WHERE scan_id = $1 AND revision = $2',
      [scanId, expectedRevision],
    );
    const candidates = prior.rows[0]?.candidates ?? [];
    await client.query(
      `INSERT INTO seporsee.scan_revisions (scan_id, revision, meal, candidates, result)
       VALUES ($1, $2, $3, $4, $5)`,
      [scanId, updated.current_revision, storedMeal, JSON.stringify(candidates), calculation],
    );
    return {
      status: 201,
      scan: formatMealScan({
        scanId,
        revision: updated.current_revision,
        mediaId: updated.media_id,
        meal: storedMeal,
        candidates,
        result: calculation,
      }),
    } as const;
  });
}
