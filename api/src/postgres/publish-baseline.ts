/**
 * CLI operator untuk menerbitkan dokumen legal resmi (UU PDP) dan katalog pangan TKPI terkurasi
 * ke database target (termasuk staging/produksi) secara idempoten.
 */
import { randomUUID } from 'node:crypto';
import pg from 'pg';

import { loadDatabaseConnection } from '../config/database.ts';
import { TKPI_BASELINE_ITEMS, TKPI_SOURCE } from './catalog-baseline.ts';
import { LEGAL_BASELINE_DOCS } from './legal-baseline.ts';

async function main() {
  const connection = loadDatabaseConnection('MIGRATION_DATABASE_URL', process.env);
  if (!connection) throw new Error('Set MIGRATION_DATABASE_URL to publish baseline data');

  const client = new pg.Client({ ...connection, connectionTimeoutMillis: 10_000 });
  await client.connect();
  try {
    await client.query('BEGIN');

    for (const doc of LEGAL_BASELINE_DOCS) {
      await client.query(
        `INSERT INTO seporsee.legal_documents (kind, version, effective_on, title, body)
         VALUES ($1, $2, $3::date, $4, $5)
         ON CONFLICT (kind, version) DO UPDATE SET
           effective_on = EXCLUDED.effective_on,
           title = EXCLUDED.title,
           body = EXCLUDED.body`,
        [doc.kind, doc.version, doc.effectiveOn, doc.title, doc.body],
      );
    }

    const { rows: srcRows } = await client.query<{ id: string }>(
      `INSERT INTO seporsee.catalog_sources (id, code, version, title, publisher, status, published_at)
       VALUES ($1, $2, $3, $4, $5, 'published', clock_timestamp())
       ON CONFLICT (code, version) DO UPDATE SET
         title = EXCLUDED.title,
         publisher = EXCLUDED.publisher,
         status = 'published'
       RETURNING id`,
      [
        TKPI_SOURCE.id,
        TKPI_SOURCE.code,
        TKPI_SOURCE.version,
        TKPI_SOURCE.title,
        TKPI_SOURCE.publisher,
      ],
    );
    const sourceId = srcRows[0]?.id ?? TKPI_SOURCE.id;

    for (const item of TKPI_BASELINE_ITEMS) {
      await client.query(
        `INSERT INTO seporsee.food_catalog_items (
           id, source_id, food_code, name, aliases, search_aliases, preparation,
           basis_grams, edible_portion_ratio, default_serving_grams,
           energy_kcal, carbohydrate_g, protein_g, fat_g, fiber_g, sugar_g, sodium_mg,
           allergens, calculation_note
         )
         VALUES (
           $1, $2, $3, $4, $5, $6, $7,
           100, $8, $9,
           $10, $11, $12, $13, $14, $15, $16,
           $17, $18
         )
         ON CONFLICT (source_id, food_code) DO UPDATE SET
           name = EXCLUDED.name,
           aliases = EXCLUDED.aliases,
           search_aliases = EXCLUDED.search_aliases,
           preparation = EXCLUDED.preparation,
           edible_portion_ratio = EXCLUDED.edible_portion_ratio,
           default_serving_grams = EXCLUDED.default_serving_grams,
           energy_kcal = EXCLUDED.energy_kcal,
           carbohydrate_g = EXCLUDED.carbohydrate_g,
           protein_g = EXCLUDED.protein_g,
           fat_g = EXCLUDED.fat_g,
           fiber_g = EXCLUDED.fiber_g,
           sugar_g = EXCLUDED.sugar_g,
           sodium_mg = EXCLUDED.sodium_mg,
           allergens = EXCLUDED.allergens,
           calculation_note = EXCLUDED.calculation_note`,
        [
          randomUUID(),
          sourceId,
          item.code,
          item.name,
          item.aliases,
          item.searchAliases,
          item.preparation,
          item.edibleRatio,
          item.defaultGrams,
          item.energyKcal,
          item.carbG,
          item.proteinG,
          item.fatG,
          item.fiberG,
          item.sugarG,
          item.sodiumMg,
          item.allergens,
          item.note,
        ],
      );
    }

    await client.query('COMMIT');
    console.info(
      `Published ${LEGAL_BASELINE_DOCS.length} legal documents and ${TKPI_BASELINE_ITEMS.length} TKPI catalog items.`,
    );
  } catch (error) {
    await client.query('ROLLBACK').catch(() => {});
    throw error;
  } finally {
    await client.end();
  }
}

main().catch((error) => {
  console.error(
    `Publish baseline failed: ${error instanceof Error ? error.message : 'unknown error'}`,
  );
  process.exitCode = 1;
});
