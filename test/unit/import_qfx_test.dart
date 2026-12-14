import 'package:flutter_test/flutter_test.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/views/imports/formats/qfx_import_view.dart';
import 'package:money/views/imports/shared/data_import_view.dart';

// Mock classes for dependencies

void main() {
  setUp(() {
    DataFileController.instance = DataFileController();
  });

  tearDown(() {
    DataFileController.instance = null;
  });

  test('importQFX reads file and parses OFX correctly', () async {
    const String fileContent =
        '''<OFX><BANKACCTFROM><BANKID>123456<ACCTID>00001 99-55555<ACCTTYPE>SAVINGS</BANKACCTFROM><BANKTRANLIST><STMTTRN><TRNTYPE>DEBIT<DTPOSTED>20230810<TRNAMT>-50.00<NAME>Sample Transaction</STMTTRN></BANKTRANLIST></OFX>''';
    importQfxFromString(null, fileContent, Data());
  });

  test('OfxBankInfo.fromOfx parses account information correctly', () {
    const String ofxContent = '''<BANKACCTFROM><BANKID>123456<ACCTID>00001 99-55555<ACCTTYPE>SAVINGS</BANKACCTFROM>''';

    final OfxBankInfo bankInfo = OfxBankInfo.fromOfx(ofxContent);

    expect(bankInfo.id, '123456');
    expect(bankInfo.accountId, '00001 99-55555');
    expect(bankInfo.accountType, 'SAVINGS');
  });

  test('getInvestmentCategoryFromOfxType returns correct category ID', () {
    final ImportEntry mockEntry = ImportEntry(
      type: 'CREDIT',
      date: DateTime.now(),
      amount: 100.0,
      name: 'Sample Name',
      fitid: '12345',
      memo: 'Sample Memo',
      number: '123',
    );

    final int categoryId = getInvestmentCategoryFromOfxType(mockEntry, Data());
    expect(categoryId, Data().categories.investmentCredit.fieldId.value);
  });

  test('getTransactionFromOFX parses transactions correctly', () {
    const String ofxContent =
        '''<OFX><BANKTRANLIST><STMTTRN><TRNTYPE>CREDIT<DTPOSTED>20230810<TRNAMT>50.00<NAME>Sample Transaction</STMTTRN></BANKTRANLIST></OFX>''';

    final List<ImportEntry> transactions = getTransactionFromOFX(ofxContent);

    expect(transactions.length, 1);
    expect(transactions.first.type, 'CREDIT');
    expect(transactions.first.amount, 50.0);
  });

  test('findAndGetValueOf returns correct value from line', () {
    const String line = '<ACCTID>00001 99-55555';
    final String value = findAndGetValueOf(line, '<ACCTID>', '');
    expect(value, '00001 99-55555');
  });

  test('getValuePortion extracts value correctly', () {
    const String line = '<ACCTID>00001 99-55555</ACCTID>';
    final String value = getValuePortion(line);
    expect(value, '00001 99-55555');
  });
  test('getInvestmentCategoryFromOfxType maps each OFX type to its investment category', () {
    /// Returns the category picked for an entry of [type] and [amount].
    int categoryFor(String type, [double amount = 1]) => getInvestmentCategoryFromOfxType(
      ImportEntry(type: type, date: DateTime(2024), amount: amount, name: 'n', fitid: 'f'),
      Data(),
    );

    expect(categoryFor('DEBIT'), Data().categories.investmentDebit.fieldId.value);
    expect(categoryFor('INT'), Data().categories.investmentInterest.fieldId.value);
    expect(categoryFor('DIV'), Data().categories.investmentDividends.fieldId.value);
    expect(categoryFor('FEE'), Data().categories.investmentFees.fieldId.value);
    expect(categoryFor('SRVCHG'), Data().categories.investmentFees.fieldId.value);
    for (final String cashType in <String>[
      'DEP',
      'ATM',
      'POS',
      'PAYMENT',
      'CASH',
      'DIRECTDEP',
      'DIRECTDEBIT',
      'REPEATPMT',
      'CHECK',
      'OTHER',
    ]) {
      expect(categoryFor(cashType, 5), Data().categories.investmentCredit.fieldId.value, reason: cashType);
      expect(categoryFor(cashType, -5), Data().categories.investmentDebit.fieldId.value, reason: cashType);
    }
    expect(categoryFor('XFER'), Data().categories.investmentTransfer.fieldId.value);
    expect(categoryFor('UNKNOWN'), -1);
  });

  test('getTransactionFromOFX returns nothing for empty content', () {
    expect(getTransactionFromOFX(''), isEmpty);
  });

  test('getTransactionFromOFX skips and counts transactions with a malformed amount or date', () {
    const String ofxContent =
        '''<OFX><BANKTRANLIST><STMTTRN><TRNTYPE>DEBIT<DTPOSTED>20230810<TRNAMT>abc<NAME>Bad amount</STMTTRN><STMTTRN><TRNTYPE>DEBIT<DTPOSTED>not-a-date<TRNAMT>-1.00<NAME>Bad date</STMTTRN><STMTTRN><TRNTYPE>DEBIT<DTPOSTED>20230811<TRNAMT>-5.00<NAME>Good</STMTTRN></BANKTRANLIST></OFX>''';
    final ImportDiagnostics diagnostics = ImportDiagnostics();

    final List<ImportEntry> transactions = getTransactionFromOFX(ofxContent, diagnostics: diagnostics);

    expect(transactions.map((ImportEntry entry) => entry.name), <String>['Good']);
    expect(diagnostics.skippedByReason, <String, int>{'invalidAmount': 1, 'invalidDate': 1});
  });
}
