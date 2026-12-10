# Media, documents, and retention

Store bytes in private buckets. PostgreSQL holds media ID, owner, parent draft/entry, type, size, optional checksum, state, and timestamps. A validated filename can be stored as display metadata. Generate paths from opaque IDs and keep emails, names, and food descriptions out of keys.

## Object keys

```text
seporsee-media-<env>/
  drafts/<account-id>/<scan-id>/<media-id>/analysis.<ext>
  journal/<account-id>/<entry-id>/<media-id>/image.<ext>
  journal/<account-id>/<entry-id>/<media-id>/thumbnail.<ext>
seporsee-knowledge-<env>/
  incoming/<document-id>/<upload-id>/source.pdf
  sources/<document-id>/<version-id>/source.pdf
```

Use `dev`, `test`, `staging`, or `production` in bucket names. The local SeaweedFS development data directory is `api/.local/uploads/`. The separate test volume is `api/.local/uploads-test/`. Git ignores both directories. Inspect objects through local S3 so SeaweedFS stays responsible for its metadata. Production uses private Cloudflare R2 and the same Fastify S3 operations through endpoint configuration. [Native setup and smoke test](deployment.md#native-seaweedfs-on-windows) · [Synthetic assets](../../../assets/illustrations/README.md)

## Intake and access

1. Android gates meals with ML Kit and reads labels locally. Run the relevant OCR before aggressive compression. Fastify enforces authorization, a format and extension allowlist, declared MIME type and actual contents, streaming byte limits, dimensions, and decoded pixel limits. Choose tested formats such as JPEG and PNG for the first slice. Generate the stored extension from verified content.
2. Normalize and decode within memory and processing limits. Strip location metadata, persist privately, and remove partial uploads. `POST /v1/media/uploads` accepts bounded raw binary `image/jpeg` or `image/png` payloads (`<= 5 MB`) with validated `purpose` and optional `entryId` query parameters. If direct upload becomes necessary later, use a short-lived signed URL for a single operation and key, validate the expected owner, size, and content of the staged object, and commit access only after verification. Configure CORS only for a documented browser use case.
3. Before serving a photo check owner, state and `expiresAt`. Any signed GET must expire at or before the object deadline. For immediate explicit revocation, authorize through Fastify on each download or ensure object deletion before acknowledging revocation. Verify cache behavior, disable public access and avoid the public R2 development domain.
4. Operator PDF intake is private. Validate format, page count and size. Extract with resource and access limits and disable active content. Keep a source hash and provenance. Publish after review. Treat extracted text and OCR as data in retrieval and model contexts.

## Lifecycle

| Asset | Policy |
| --- | --- |
| Scan draft photo | Delete when the active flow no longer needs it or the configured short TTL ends. Reconcile retakes, cancellation, orphan uploads and partial failures. |
| Server journal photo and thumbnail | End access **10 days after Tambahkan ke Jurnal**. Delete all in-scope versions and derivatives through a scheduled cleanup job with retry. Verify cleanup lag, interrupted jobs and offline saves. Entry data and nutrition results remain available. |
| Local photo | Use persistent app-private, per-account storage. Render the local copy, then active server media, then a bundled placeholder. Apply explicit deletions on synced devices. |
| Knowledge PDF | Retain, version or remove according to source permissions and the review process. Keep the knowledge bucket separate from user media. |

Keep the original deadline in PostgreSQL. Claim bounded cleanup batches atomically and allow retries to treat an already absent object as success. R2 lifecycle rules follow object age and physical deletion can lag. Use prefix lifecycle as a fallback after validating the application-owned deadline and independent cleanup. Check versioning, backups and caches for retained copies. Separate PDF backups from journal photos and protect restores from resurrecting expired data.

For upload retry, check the original expiry before receiving a stream and again before committing the media link. If finalization races expiry or explicit deletion, clean up the pending object and keep it private. Test the result with two concurrent requests and a controlled clock.

[R2 S3 API](https://developers.cloudflare.com/r2/api/s3/api/) · [R2 lifecycle](https://developers.cloudflare.com/r2/buckets/object-lifecycles/) · [OWASP upload guidance](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html) · [OpenSpec journal lifecycle](../../../openspec/changes/plan-android-backend-prototype/design.md#4-save-sync-and-delete)

## Local knowledge intake samples

Place PDFs supplied for local testing under the Git-ignored `api/.local/knowledge/incoming/`. Record the publisher, version, reference URL, checksum, readable pages, and review status. Keep samples in review until their contents and intended use are approved under [OpenSpec task 4.1](../../../openspec/changes/plan-android-backend-prototype/tasks.md#4-knowledge-and-assistant).

On 2026-12-07, the workspace staged `peraturan-bgn-no-5-2026-mbg.pdf` as a retrieval sample in review. The title and publisher match [the JDIH BPK record](https://peraturan.bpk.go.id/Details/350933/peraturan-bgn-no-5-tahun-2026). All eight pages had a readable text layer and the rendered cover matched the document identification. The local copy matched the supplied PDF SHA-256 `2f16492a6d33c79c0b5d8ee3f3ba442fe98e1671e8e3b11cf6e61981d97b661a`.

On 2026-12-10, the workspace added and compressed six official Indonesian nutrition and food-label regulations using `scripts/compress-knowledge-pdf.py` (PyMuPDF lossless text preservation + embedded raster compression) before archiving to Cloudflare R2 (`seporsee-knowledge-prod/sources/<document-id>/<version-id>/source.pdf`) and publishing to Supabase PostgreSQL RAG (733 indexed chunks across 268 readable pages):

| Slug | Regulation | Readable Pages | Chunks | Compressed R2 Size | JDIH BPK Reference |
| --- | --- | --- | --- | --- | --- |
| `bgn-peraturan-5-2026` | Peraturan BGN No. 5/2026 (Standar Gizi MBG) | 8/8 | 24 | 1.40 MB | [BPK 350933](https://peraturan.bpk.go.id/Details/350933/peraturan-bgn-no-5-tahun-2026) |
| `permenkes-41-2014-pgs` | Permenkes No. 41/2014 (Pedoman Gizi Seimbang) | 93/96 | 271 | 1.51 MB | [BPK 119080](https://peraturan.bpk.go.id/Details/119080/permenkes-no-41-tahun-2014) |
| `permenkes-28-2019-akg` | Permenkes No. 28/2019 (Angka Kecukupan Gizi) | 34/34 | 85 | 920 KB | [BPK 138621](https://peraturan.bpk.go.id/Details/138621/permenkes-no-28-tahun-2019) |
| `perbpom-10-2026-ing` | Peraturan BPOM No. 10/2026 (Informasi Nilai Gizi) | 73/73 | 205 | 2.96 MB | [BPK 357840](https://peraturan.bpk.go.id/Details/357840/peraturan-bpom-no-10-tahun-2026-informasi-nilai-gizi-pada-label-pangan-olahan) |
| `perbpom-31-2018-label-pangan` | Peraturan BPOM No. 31/2018 (Label Pangan Olahan) | 42/43 | 105 | 309 KB | [BPK 219910](https://peraturan.bpk.go.id/Details/219910/peraturan-bpom-no-31-tahun-2018) |
| `perbpom-1-2022-klaim-label` | Peraturan BPOM No. 1/2022 (Pengawasan Klaim Label) | 18/91 | 43 | 3.72 MB | [BPK 223956](https://peraturan.bpk.go.id/Details/223956/peraturan-bpom-no-1-tahun-2022) |
