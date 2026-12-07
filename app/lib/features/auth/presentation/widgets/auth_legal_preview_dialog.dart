import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';

/// Menampilkan dialog ringkasan dokumen Syarat & Ketentuan atau Kebijakan Privasi.
Future<void> showAuthLegalPreviewDialog(
  BuildContext context, {
  required bool isTerms,
}) async {
  final l10n = AppLocalizations.of(context);
  // TODO(auth): arahkan ke layar penuh 06-syarat-ketentuan-dan-privasi saat tersedia.
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(
          isTerms ? l10n.legalTermsSummaryTitle : l10n.legalPrivacySummaryTitle,
        ),
        content: SingleChildScrollView(
          child: Text(
            isTerms ? l10n.legalTermsSummaryBody : l10n.legalPrivacySummaryBody,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.legalPreviewClose),
          ),
        ],
      );
    },
  );
}
