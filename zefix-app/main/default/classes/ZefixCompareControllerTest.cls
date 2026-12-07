@IsTest
private class ZefixCompareControllerTest {
  @IsTest
  static void previewReturnsCurrentAndProposal() {
    System.runAs(ZefixTestData.zefixUser()) {
      Account acc = ZefixTestData.insertAccount();

      ZefixCompareController.Preview p = ZefixCompareController.preview(
        acc.Id,
        ZefixTestData.DETAIL_JSON
      );

      Assert.areEqual('Bekon Koralle', p.current.Name);
      Assert.areEqual('Altdorf', p.current.BillingCity);
      Assert.areEqual('Bekon-Koralle AG', p.proposal.proposedName);
      Assert.areEqual('ACTIVE', p.proposal.status);

      Map<String, String> byApi = new Map<String, String>();
      for (ZefixCompareController.FieldValue fv : p.zefixFields) {
        byApi.put(fv.apiName, fv.value);
      }
      Assert.areEqual('Bekon-Koralle AG', byApi.get('Zefix_Name__c'));
      Assert.areEqual(
        '276064',
        byApi.get('Zefix_EHRAID__c'),
        'no decimal places on ids'
      );
      Assert.areEqual('1000000', byApi.get('Zefix_Capital__c'));
      Assert.areNotEqual(
        'CORPORATION',
        byApi.get('Zefix_LegalForm__c'),
        'picklist values are shown with their label'
      );
      Assert.isNotNull(byApi.get('Zefix_LegalForm__c'));
      Assert.areEqual('01.07.2026', byApi.get('Zefix_LastSogcDate__c'));
      Assert.isFalse(
        byApi.containsKey('Zefix_DeletionDate__c'),
        'empty values are left out'
      );
      Assert.areEqual(
        Schema.SObjectType.Account.fields.Zefix_Name__c.getLabel()
          .removeStart('Zefix '),
        p.zefixFields[0].label,
        'label without the Zefix prefix'
      );
    }
  }

  @IsTest
  static void previewWrapsErrors() {
    System.runAs(ZefixTestData.zefixUser()) {
      Account acc = ZefixTestData.insertAccount();
      try {
        ZefixCompareController.preview(acc.Id, 'kein json');
        Assert.fail('expected AuraHandledException');
      } catch (AuraHandledException e) {
        Assert.isNotNull(e.getMessage());
      }
    }
  }
}
