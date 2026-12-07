@IsTest
private class ZefixMapperTest {
  @IsTest
  static void mapsDetailResponse() {
    ZefixMapper.Result r = ZefixMapper.fromJson(ZefixTestData.DETAIL_JSON);
    Account a = r.zefixValues;

    Assert.areEqual(276064, a.Zefix_EHRAID__c);
    Assert.areEqual('CHE-101.889.707', a.Zefix_UID__c);
    Assert.areEqual('Bekon-Koralle AG', a.Zefix_Name__c);
    Assert.areEqual('CORPORATION', a.Zefix_LegalForm__c);
    Assert.areEqual('0106', a.Zefix_LegalFormCode__c);
    Assert.areEqual('ACTIVE', a.Zefix_Status__c);
    Assert.isNull(a.Zefix_DeletionDate__c);
    Assert.areEqual('LU', a.Zefix_Canton__c);
    Assert.areEqual('Dagmersellen', a.Zefix_LegalSeat__c);
    Assert.areEqual('Baselstrasse 61', a.Zefix_Street__c);
    Assert.areEqual('6252', a.Zefix_PostalCode__c);
    Assert.areEqual('Dagmersellen', a.Zefix_City__c);
    Assert.areEqual(
      'Herstellung von und Handel mit technischen Artikeln.',
      a.Zefix_Purpose__c
    );
    Assert.areEqual(1000000, a.Zefix_Capital__c);
    Assert.areEqual('CHF', a.Zefix_CapitalCurrency__c);
    Assert.areEqual('Bekon-Hettich AG', a.Zefix_FormerNames__c);
    Assert.areEqual('KPMG AG', a.Zefix_Auditors__c);
    Assert.areEqual(Date.newInstance(2026, 7, 1), a.Zefix_LastSogcDate__c);
    Assert.isTrue(a.Zefix_ExcerptUrl__c.startsWith('https://lu.chregister.ch'));
    Assert.isNotNull(a.Zefix_LastSync__c);

    Assert.areEqual('Bekon-Koralle AG', r.proposedName);
    Assert.areEqual('Baselstrasse 61', r.proposedStreet);
    Assert.areEqual('6252', r.proposedPostalCode);
    Assert.areEqual('Dagmersellen', r.proposedCity);
    Assert.areEqual('CHE-101.889.707', r.proposedUid);
  }

  @IsTest
  static void shabMessagesNewestFirstStrippedAndLimited() {
    Account a = ZefixMapper.fromJson(ZefixTestData.DETAIL_JSON).zefixValues;
    String shab = a.Zefix_SogcPublications__c;

    Assert.isTrue(
      shab.startsWith('01.07.2026: Bekon-Koralle AG, in Dagmersellen.'),
      'newest first, tags removed: ' + shab
    );
    Assert.isFalse(shab.contains('<FT'), 'FT tags must be stripped');
    Assert.isTrue(shab.contains('23.10.2024: Zweitälteste Meldung.'));
    Assert.isTrue(shab.contains('13.07.2021: Dritte Meldung.'));
    Assert.isFalse(
      shab.contains('Vierte Meldung'),
      'only the newest ' + ZefixMapper.MAX_SHAB_MESSAGES + ' messages'
    );
  }

  @IsTest
  static void plainTextDecodesEntitiesAndSpaces() {
    Assert.areEqual(
      'Stammanteil von CHF 1\'000.00. Müller & Co., "Basel".',
      ZefixMapper.plainText(
        '<FT TYPE=P>Stammanteil</FT> von CHF 1&apos;000.00.<BR/>' +
        'M&uuml;ller &amp; Co.,&nbsp; &quot;Basel&quot;.'
      )
    );
    Assert.areEqual('CHF 2\'500', ZefixMapper.plainText('CHF 2&#39;500'));
    Assert.isNull(ZefixMapper.plainText(null));

    String json =
      '{"name":"X AG","purpose":"Handel &amp; Beratung",' +
      '"sogcPub":[{"sogcDate":"2026-01-02","message":"Kapital CHF 100&apos;000.00"}]}';
    Account a = ZefixMapper.fromJson(json).zefixValues;
    Assert.areEqual('Handel & Beratung', a.Zefix_Purpose__c);
    Assert.areEqual(
      '02.01.2026: Kapital CHF 100\'000.00',
      a.Zefix_SogcPublications__c
    );
  }

  @IsTest
  static void acceptsSingleObjectAndBuildsFullAddress() {
    String json =
      '{"name":"Test GmbH","uid":"CHE-123.456.789","status":"CANCELLED","deletionDate":"2025-02-03",' +
      '"legalForm":{"uid":"0107","name":{"de":"Gesellschaft mit beschränkter Haftung"}},' +
      '"address":{"street":"Hauptstrasse","houseNumber":"5a","careOf":"Treuhand AG","poBox":"Postfach 12","addon":"3. OG","swissZipCode":"3000","city":"Bern"},' +
      '"capitalNominal":"20000.00","capitalCurrency":"CHF"}';
    ZefixMapper.Result r = ZefixMapper.fromJson(json);
    Account a = r.zefixValues;

    Assert.areEqual('CHE-123.456.789', a.Zefix_UID__c);
    Assert.areEqual(
      'c/o Treuhand AG, Hauptstrasse 5a, 3. OG, Postfach 12',
      a.Zefix_Street__c
    );
    Assert.areEqual(Date.newInstance(2025, 2, 3), a.Zefix_DeletionDate__c);
    Assert.areEqual(
      'LIMITED_LIABILITY_COMPANY',
      a.Zefix_LegalForm__c,
      'no id: matched by German name'
    );
    Assert.areEqual('0107', a.Zefix_LegalFormCode__c);
    Assert.areEqual(20000, a.Zefix_Capital__c);
    Assert.isNull(a.Zefix_EHRAID__c);
    Assert.isNull(a.Zefix_SogcPublications__c);
  }

  @IsTest
  static void legalFormUnknownOrNumericPoBox() {
    String json =
      '{"name":"Neu AG","legalForm":{"id":99,"uid":"0199","name":{"de":"Neue Form"}},' +
      '"address":{"street":"Weg","houseNumber":"1","poBox":"345","swissZipCode":"8000","city":"Zürich"}}';
    Account a = ZefixMapper.fromJson(json).zefixValues;
    Assert.isNull(a.Zefix_LegalForm__c, 'unknown legal form stays empty');
    Assert.areEqual('0199', a.Zefix_LegalFormCode__c);
    Assert.areEqual(
      'Weg 1, ' + System.Label.Zefix_PoBox + ' 345',
      a.Zefix_Street__c
    );
  }

  @IsTest
  static void normalizeUidHandlesFormats() {
    Assert.areEqual(
      'CHE-101.889.707',
      ZefixMapper.normalizeUid('CHE101889707')
    );
    Assert.areEqual(
      'CHE-101.889.707',
      ZefixMapper.normalizeUid('che-101.889.707')
    );
    Assert.areEqual(
      'CH-254.9.000.039-9',
      ZefixMapper.normalizeUid(' CH-254.9.000.039-9 ')
    );
    Assert.isNull(ZefixMapper.normalizeUid(''));
    Assert.isNull(ZefixMapper.normalizeUid(null));
  }

  @IsTest
  static void truncatesOverlongText() {
    String longName = 'A'.repeat(300);
    Account a = ZefixMapper.fromJson('{"name":"' + longName + '"}').zefixValues;
    Assert.areEqual(255, a.Zefix_Name__c.length());
  }

  @IsTest
  static void applyToCopiesZefixFieldsAndOverrides() {
    ZefixMapper.Result r = ZefixMapper.fromJson(ZefixTestData.DETAIL_JSON);
    Account target = new Account(Name = 'Alt', BillingCity = 'Altdorf');
    ZefixMapper.applyTo(target, r, false, false);
    Assert.areEqual('Alt', target.Name);
    Assert.areEqual('Altdorf', target.BillingCity);
    Assert.areEqual('Bekon-Koralle AG', target.Zefix_Name__c);
    ZefixMapper.applyTo(target, r, true, true);
    Assert.areEqual('Bekon-Koralle AG', target.Name);
    Assert.areEqual('Baselstrasse 61', target.BillingStreet);
    Assert.areEqual('6252', target.BillingPostalCode);
    Assert.areEqual('Dagmersellen', target.BillingCity);
    Assert.areEqual('CH', ZefixTestData.countryOf(target));
    Assert.areEqual('CHE-101.889.707', target.Zefix_UID__c);
  }

  @IsTest
  static void rejectsInvalidInput() {
    for (
      String bad : new List<String>{ null, '', '[]', 'not json', '"string"' }
    ) {
      try {
        ZefixMapper.fromJson(bad);
        Assert.fail('expected exception for ' + bad);
      } catch (ZefixMapper.ZefixMappingException e) {
        Assert.isTrue(
          new Set<String>{
              System.Label.Zefix_Error_EmptyResponse,
              System.Label.Zefix_Error_NoCompany,
              System.Label.Zefix_Error_UnexpectedFormat
            }
            .contains(e.getMessage()) ||
          e.getMessage()
            .startsWith(
              System.Label.Zefix_Error_InvalidJson.substringBefore('{0}')
            ),
          e.getMessage()
        );
      }
    }
  }
}
