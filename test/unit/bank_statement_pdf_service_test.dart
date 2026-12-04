import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/services/bank_statement_pdf_service.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  group('BankStatementPdfService', () {
    test('detects EUR when statement text contains spaced currency token', () {
      const BankStatementPdfService service = BankStatementPdfService();

      final BankStatementParseResult result = service.parseExtractedText(
        rawText: '''
PREVIOUS BALANCE IN EUR 433.584,71
03-02-25 492 03-02-25 DEBIT /ENDESA ENERGIA 32,67
03-02-25 824 01-02-25 VISA CLASSIC BILL 411,14
03-02-25 825 01-02-25 VISA CLASSIC BILL 3.092,78
''',
        filePath: '/tmp/statement.pdf',
      );

      expect(result.detectedCurrencyCode, 'EUR');
    });

    test('parses debit-column euro statement rows with ambiguous dates as DD-MM when a peer date is day-first', () {
      const BankStatementPdfService service = BankStatementPdfService();

      final BankStatementParseResult result = service.parseExtractedText(
        rawText: '''
Date Ref Value Dat. Description Debit (-)
03-02-25 492 03-02-25 DEBIT /ENDESA ENERGIA 32,67
03-02-25 824 01-02-25 VISA CLASSIC BILL 411,14
03-02-25 825 01-02-25 VISA CLASSIC BILL 3.092,78
04-02-25 159 04-02-25 DEBIT /O2 MOVIL 2,58
17-02-25 937 17-02-25 DEBIT /MEO ENERGIA 43,64
''',
        filePath: '/tmp/statement.pdf',
      );

      expect(result.transactions.length, 5);
      // 17-02-25 only fits DD-MM, so ambiguous dates in the same document are read as DD-MM.
      expect(result.transactions[0].date, DateTime(2025, 2, 3));
      expect(result.transactions[0].amount, '32,67');
      expect(result.transactions[1].amount, '411,14');
      expect(result.transactions[2].amount, '3.092,78');
      expect(result.transactions[3].date, DateTime(2025, 2, 4));
      expect(result.transactions[3].amount, '2,58');
      expect(result.transactions[4].date, DateTime(2025, 2, 17));
      expect(result.transactions[4].amount, '43,64');
    });

    test('parses statement rows with ref and secondary value dates', () {
      const BankStatementPdfService service = BankStatementPdfService();

      final BankStatementParseResult result = service.parseExtractedText(
        rawText: '''
Date Ref Value Dat. Description Debit (-)
02-10-24 824 01-10-24 VISA CLASSIC BILL 1.874,05
02-10-24 825 01-10-24 VISA CLASSIC BILL 1.114,51
02-10-24 492 02-10-24 DEBIT /ENDESA ENERGIA 15,954
04-10-24 159 04-10-24 DEBIT /O2 FIBRA 65,004
08-10-24 937 08-10-24 DEBIT /MEO, SA 74,974
''',
        filePath: '/tmp/statement.pdf',
      );

      expect(result.transactions.length, 5);
      // Ambiguous dates: first=month, second=day.
      expect(result.transactions[0].date, DateTime(2024, 2, 10));
      expect(result.transactions[0].amount, '1.874,05');
      expect(result.transactions[1].date, DateTime(2024, 2, 10));
      expect(result.transactions[1].amount, '1.114,51');
      expect(result.transactions[2].date, DateTime(2024, 2, 10));
      expect(result.transactions[2].amount, '15,954');
      expect(result.transactions[3].date, DateTime(2024, 4, 10));
      expect(result.transactions[3].amount, '65,004');
      expect(result.transactions[4].date, DateTime(2024, 8, 10));
      expect(result.transactions[4].amount, '74,974');
    });

    test('parses Bankinter-style two-line rows with posting line and details line', () {
      const BankStatementPdfService service = BankStatementPdfService();

      final BankStatementParseResult result = service.parseExtractedText(
        rawText: '''
Date Ref Value Dat. Description Debit (-) Credit (+) Balance
03-03-25 824
01-03-25 VISA CLASSIC BILL 322,32 355.958,36
03-03-25 825
01-03-25 VISA CLASSIC BILL 1.795,33 354.163,03
04-03-25 611
04-03-25 DEBIT /O2 FIBRA 97,28 354.065,75
26-03-25 150
26-03-25 TRANS OTH COMP Rent Matosinhos 1.550,00 322.031,36
''',
        filePath: '/tmp/statement.pdf',
      );

      expect(result.transactions.length, 4);
      expect(result.transactions[0].description, 'VISA CLASSIC BILL');
      expect(result.transactions[0].amount, '322,32');
      expect(result.transactions[1].amount, '1.795,33');
      expect(result.transactions[2].description, 'DEBIT /O2 FIBRA');
      expect(result.transactions[3].description, 'TRANS OTH COMP Rent Matosinhos');
      expect(result.transactions[3].amount, '1.550,00');
    });

    group('dot-separated dates', () {
      test('YYYY-MM-DD with spaced thousands not matched by fallback regex', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Date Ref Value Dat. Description Debit (-)
2024-10-02 824 2024-10-01 VISA CLASSIC BILL 1 874,05
2024-10-02 825 2024-10-01 VISA CLASSIC BILL 1 114,51
''',
          filePath: '/tmp/statement.pdf',
        );

        // YYYY-MM-DD format not matched by regex (requires 1-2 digit date parts).
        expect(result.transactions, isEmpty);
      });

      test('year-first dates not matched by fallback regex', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Date Description Amount
2024-10-02 ENDESA ENERGIA 15,954
2024-10-04 O2 FIBRA 65,004
2024-10-08 MEO, SA 74,974
''',
          filePath: '/tmp/statement.pdf',
        );

        expect(result.transactions, isEmpty);
      });

      test('dot-separated dates not matched by fallback regex', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Date Description Amount
03.02.2025 ENDESA ENERGIA 32,67
04.02.2025 O2 MOVIL 2,58
17.02.2025 MEO ENERGIA 43,64
''',
          filePath: '/tmp/statement.pdf',
        );

        // Dot separator not supported by fallback regex (only / and -).
        expect(result.transactions, isEmpty);
      });

      test('dot-separated dates with 2-digit year not matched by fallback regex', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Date Description Amount
03.02.25 ENDESA ENERGIA 32,67
''',
          filePath: '/tmp/statement.pdf',
        );

        expect(result.transactions, isEmpty);
      });
    });

    group('euro symbol amounts', () {
      test('preserves raw amount token including stray OCR digits', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Date Description Debit (-)
04-10-24 GYM MEMBERSHIP 15,954
08-10-24 MOBILE BILL 65,004
18-10-24 STREAMING 43,164
''',
          filePath: '/tmp/statement.pdf',
        );

        expect(result.transactions.length, 3);
        // Amount is now the raw token string.
        expect(result.transactions[0].amount, '15,954');
        expect(result.transactions[1].amount, '65,004');
        expect(result.transactions[2].amount, '43,164');
      });

      test('euro symbol prefix not matched by fallback regex', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Date Description Debit (-)
03-02-25 ENDESA ENERGIA €32,67
04-02-25 O2 MOVIL €2,58
''',
          filePath: '/tmp/statement.pdf',
        );

        // € not supported by fallback amount regex (only \$).
        expect(result.transactions, isEmpty);
      });

      test('parses amounts with dollar symbol prefix in debit column', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Date Description Debit (-)
02-03-25 ELECTRIC COMPANY \$100.50
''',
          filePath: '/tmp/statement.pdf',
        );

        expect(result.transactions.length, 1);
        // Amount is now the raw token string.
        expect(result.transactions[0].amount, '\$100.50');
      });

      test('extracts euro amounts from balance lines', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Opening Balance: €1,234.56
Ending Balance: €2,345.67
''',
          filePath: '/tmp/statement.pdf',
        );

        expect(result.statementBalance, 2345.67);
      });

      test('euro symbol with leading negative sign not matched by fallback regex', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Date Description Amount
03-02-25 ENDESA ENERGIA -€32,67
04-02-25 O2 MOVIL -€2,58
''',
          filePath: '/tmp/statement.pdf',
        );

        // -€ prefix not supported by fallback amount regex.
        expect(result.transactions, isEmpty);
      });
    });

    test('rejects Bankinter header metadata lines as transactions', () {
      const BankStatementPdfService service = BankStatementPdfService();

      final BankStatementParseResult result = service.parseExtractedText(
        rawText: '''
Banca PersonalR.M. MADRID, T. 1.857, F. 220, H. 9.643, N.I.F. €0281.573.602.024
MONTHLY STATEMENT (October2024 )NANCY BOUCHARDCL RUIZ DE ALARCON 27 3 C28014MadridMADRID
0056Dear Ms.BOUCHARDThe following is the statement of your positions on31th October2024
01.DEPOSITS AT SIGHTCurrencyInitial balanceFinal balanceCUENTA CORRIENTE ORO
____-__-__ (0 days) ____-__-__Total €0281.573.602.024.110.489.600.000
''',
        filePath: '/tmp/statement.pdf',
      );

      expect(result.transactions, isEmpty);
    });

    test('detects credit card statements as bank statements', () {
      const BankStatementPdfService service = BankStatementPdfService();

      final BankStatementParseResult result = service.parseExtractedText(
        rawText: '''
Card Statement
Card number: 450619XXXXXXX633
Charge period: 28/04/2026 to 27/05/2026
29/04/2026 3633 MERCADONA, MATOSINHOS 24,40
03/05/2026 3633 FUCHSIA VINTAGE, 4450-078 MATO 35,25
07/05/2026 3633 PIZZERIA LAMANA, Porto 63,40
10/04/2026 3633 YE S, NIF 508896223 7,00
''',
        filePath: '/tmp/card_statement.pdf',
      );

      expect(result.isBankStatement, isTrue);
      expect(result.transactions.length, 4);
      expect(result.transactions[0].date, DateTime(2026, 4, 29));
      expect(result.transactions[0].amount, '24,40');
      expect(result.transactions[0].description, 'MERCADONA, MATOSINHOS');
      expect(result.transactions[1].description, 'FUCHSIA VINTAGE, 4450-078 MATO');
      // 29/04/2026 only fits DD/MM, so 10/04/2026 is April 10.
      expect(result.transactions[3].date, DateTime(2026, 4, 10));
      // Digits inside the description must not be merged into the amount.
      expect(result.transactions[3].description, 'YE S, NIF 508896223');
      expect(result.transactions[3].amount, '7,00');
    });

    test('detects a card statement with a single transaction', () {
      const BankStatementPdfService service = BankStatementPdfService();

      final BankStatementParseResult result = service.parseExtractedText(
        rawText: '''
Card Statement
Card number: 450619XXXXXXX633
Charge period: 27/08/2026 to 28/09/2026
03/09/2026 3633 Amazon Prime*NV4937LM4, amazon.es/prm -49,90
Total Amount 49,90
''',
        filePath: '/tmp/card_statement.pdf',
      );

      expect(result.isBankStatement, isTrue);
      expect(result.transactions.length, 1);
      expect(result.transactions[0].date, DateTime(2026, 9, 3));
      expect(result.transactions[0].description, 'Amazon Prime*NV4937LM4, amazon.es/prm');
      expect(result.transactions[0].amount, '-49,90');
    });

    test('keeps identical transactions on the same day as separate rows', () {
      const BankStatementPdfService service = BankStatementPdfService();

      final BankStatementParseResult result = service.parseExtractedText(
        rawText: '''
Card Statement
Card number: 450619XXXXXXX633
15/06/2025 3633 LE WALLACE, 75PARIS 15 -10,80
16/06/2025 3633 SERVICE NAVIGO, 75PARIS -2,50
16/06/2025 3633 SERVICE NAVIGO, 75PARIS -2,50
16/06/2025 3633 AU FIN GOURMET, PARIS -115,00
''',
        filePath: '/tmp/card_statement.pdf',
      );

      expect(result.transactions.length, 4);
      expect(result.transactions[1].description, 'SERVICE NAVIGO, 75PARIS');
      expect(result.transactions[2].description, 'SERVICE NAVIGO, 75PARIS');
      expect(result.transactions[2].amount, '-2,50');
    });

    group('account hints', () {
      test('keeps account numbers without separators, plus their last 4 digits', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: '''
Account Number: 1234-5678-9012
Acct # xx*4321
Card ending in 987654
''',
          filePath: '/tmp/statement.pdf',
        );

        expect(
          result.accountHints,
          unorderedEquals(<String>['123456789012', '9012', 'XX*4321', '4321', '987654', '7654']),
        );
      });

      test('ignores account tokens with fewer than 4 digits for the last-4 hint', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult result = service.parseExtractedText(
          rawText: 'Account: SAVINGS-12',
          filePath: '/tmp/statement.pdf',
        );

        expect(result.accountHints, <String>['SAVINGS12']);
      });

      test('makes a single dated row a bank statement when an account number is present', () {
        const BankStatementPdfService service = BankStatementPdfService();

        final BankStatementParseResult withAccount = service.parseExtractedText(
          rawText: 'Account Number: 1234-5678\n03/02/2025 COFFEE SHOP 4.50',
          filePath: '/tmp/statement.pdf',
        );
        final BankStatementParseResult withoutAccount = service.parseExtractedText(
          rawText: 'Receipt\n03/02/2025 COFFEE SHOP 4.50',
          filePath: '/tmp/statement.pdf',
        );

        expect(withAccount.isBankStatement, isTrue);
        expect(withoutAccount.transactions, hasLength(1));
        expect(withoutAccount.isBankStatement, isFalse);
      });
    });

    group('signAmountsByColumn', () {
      /// Lays out [text] as a monospaced page (10pt per character) and returns one rect per character.
      List<PdfRect> monospacedCharRects(String text) {
        final List<PdfRect> rects = <PdfRect>[];
        int column = 0;
        for (int index = 0; index < text.length; index = index + 1) {
          rects.add(PdfRect(column * 10.0, 10, column * 10.0 + 10, 0));
          column = text[index] == '\n' ? 0 : column + 1;
        }
        return rects;
      }

      test('negates debit column amounts and keeps payment column amounts positive', () {
        const BankStatementPdfService service = BankStatementPdfService();
        const String text =
            'Card Statement\n'
            '                                        Debits (€)     Payments (€)\n'
            '29/04/2026 3633 MERCADONA, MATOSINHOS        24,40\n'
            '18/05/2026 3633 ANUL. WWW.AMAZON, amzn.com/bill               20,00\n'
            'Total Amount 1.028,93 20,00';

        final String signed = service.signAmountsByColumn(text, monospacedCharRects(text));

        expect(signed, contains('MATOSINHOS        -24,40'));
        expect(signed, contains('amzn.com/bill               20,00'));
        expect(signed, contains('Total Amount 1.028,93 20,00'));
      });

      test('leaves text unchanged without a debits/payments header line', () {
        const BankStatementPdfService service = BankStatementPdfService();
        const String text =
            'Current month debits and payments with your card\n'
            '29/04/2026 3633 MERCADONA, MATOSINHOS 24,40';

        expect(service.signAmountsByColumn(text, monospacedCharRects(text)), text);
      });
    });
  });
}
