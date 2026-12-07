@IsTest
private class ZefixAccountUpdateInvocableTest {
  @IsTest
  static void writesZefixFieldsWithoutOverrides() {
    System.runAs(ZefixTestData.zefixUser()) {
      Account acc = ZefixTestData.insertAccount();
      ZefixAccountUpdateInvocable.Request req = new ZefixAccountUpdateInvocable.Request();
      req.accountId = acc.Id;
      req.detailJson = ZefixTestData.DETAIL_JSON;

      List<ZefixAccountUpdateInvocable.Response> out = ZefixAccountUpdateInvocable.run(
        new List<ZefixAccountUpdateInvocable.Request>{ req }
      );

      Assert.isTrue(out[0].success == true, 'update failed: ' + out[0].message);
      Account saved = [
        SELECT
          Name,
          BillingCity,
          Zefix_Name__c,
          Zefix_EHRAID__c,
          Zefix_Status__c,
          Zefix_LastSync__c
        FROM Account
        WHERE Id = :acc.Id
      ];
      Assert.areEqual('Bekon Koralle', saved.Name, 'name untouched');
      Assert.areEqual('Altdorf', saved.BillingCity, 'address untouched');
      Assert.areEqual('Bekon-Koralle AG', saved.Zefix_Name__c);
      Assert.areEqual(276064, saved.Zefix_EHRAID__c);
      Assert.areEqual('ACTIVE', saved.Zefix_Status__c);
      Assert.isNotNull(saved.Zefix_LastSync__c);
    }
  }

  @IsTest
  static void appliesOverrides() {
    System.runAs(ZefixTestData.zefixUser()) {
      Account acc = ZefixTestData.insertAccount();
      ZefixAccountUpdateInvocable.Request req = new ZefixAccountUpdateInvocable.Request();
      req.accountId = acc.Id;
      req.detailJson = ZefixTestData.DETAIL_JSON;
      req.applyName = true;
      req.applyAddress = true;

      List<ZefixAccountUpdateInvocable.Response> out = ZefixAccountUpdateInvocable.run(
        new List<ZefixAccountUpdateInvocable.Request>{ req }
      );

      Assert.isTrue(out[0].success == true, 'update failed: ' + out[0].message);
      Account saved = [
        SELECT Name, Zefix_UID__c, BillingStreet, BillingPostalCode, BillingCity
        FROM Account
        WHERE Id = :acc.Id
      ];
      Assert.areEqual('Bekon-Koralle AG', saved.Name);
      Assert.areEqual('Baselstrasse 61', saved.BillingStreet);
      Assert.areEqual('6252', saved.BillingPostalCode);
      Assert.areEqual('Dagmersellen', saved.BillingCity);
      Assert.areEqual('CH', ZefixTestData.savedCountry(acc.Id));
      Assert.areEqual('CHE-101.889.707', saved.Zefix_UID__c);
    }
  }

  @IsTest
  static void reportsBadJsonPerRequest() {
    System.runAs(ZefixTestData.zefixUser()) {
      Account acc = ZefixTestData.insertAccount();
      ZefixAccountUpdateInvocable.Request bad = new ZefixAccountUpdateInvocable.Request();
      bad.accountId = acc.Id;
      bad.detailJson = '[]';
      ZefixAccountUpdateInvocable.Request good = new ZefixAccountUpdateInvocable.Request();
      good.accountId = acc.Id;
      good.detailJson = ZefixTestData.DETAIL_JSON;

      List<ZefixAccountUpdateInvocable.Response> out = ZefixAccountUpdateInvocable.run(
        new List<ZefixAccountUpdateInvocable.Request>{ bad, good }
      );

      Assert.isFalse(out[0].success);
      Assert.areEqual(System.Label.Zefix_Error_NoCompany, out[0].message);
      Assert.isTrue(out[1].success == true, 'update failed: ' + out[1].message);
    }
  }

  @IsTest
  static void createsAccountWhenNoIdIsGiven() {
    System.runAs(ZefixTestData.zefixUser()) {
      ZefixAccountUpdateInvocable.Request req = new ZefixAccountUpdateInvocable.Request();
      req.detailJson = ZefixTestData.DETAIL_JSON;

      List<ZefixAccountUpdateInvocable.Response> out = ZefixAccountUpdateInvocable.run(
        new List<ZefixAccountUpdateInvocable.Request>{ req }
      );

      Assert.isTrue(out[0].success == true, 'insert failed: ' + out[0].message);
      Assert.isNotNull(out[0].accountId);
      Account saved = [
        SELECT
          Name,
          Zefix_UID__c,
          BillingStreet,
          BillingPostalCode,
          BillingCity,
          Zefix_EHRAID__c,
          Zefix_LegalForm__c
        FROM Account
        WHERE Id = :out[0].accountId
      ];
      Assert.areEqual('Bekon-Koralle AG', saved.Name);
      Assert.areEqual('Baselstrasse 61', saved.BillingStreet);
      Assert.areEqual('6252', saved.BillingPostalCode);
      Assert.areEqual('Dagmersellen', saved.BillingCity);
      Assert.areEqual('CH', ZefixTestData.savedCountry(out[0].accountId));
      Assert.areEqual('CHE-101.889.707', saved.Zefix_UID__c);
      Assert.areEqual(276064, saved.Zefix_EHRAID__c);
      Assert.areEqual('CORPORATION', saved.Zefix_LegalForm__c);
    }
  }

  @IsTest
  static void createWithoutNameReportsError() {
    System.runAs(ZefixTestData.zefixUser()) {
      ZefixAccountUpdateInvocable.Request req = new ZefixAccountUpdateInvocable.Request();
      req.detailJson = '{"uid":"CHE123456789","status":"ACTIVE"}';

      List<ZefixAccountUpdateInvocable.Response> out = ZefixAccountUpdateInvocable.run(
        new List<ZefixAccountUpdateInvocable.Request>{ req }
      );

      Assert.isFalse(out[0].success);
      Assert.isNull(out[0].accountId);
      Assert.isTrue(
        String.isNotBlank(out[0].message),
        'error message expected'
      );
    }
  }
}
