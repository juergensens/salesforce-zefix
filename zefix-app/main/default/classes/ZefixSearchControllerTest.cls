@IsTest
private class ZefixSearchControllerTest {
  @IsTest
  static void searchAndDetailReturnRawJson() {
    ZefixTestData.Mock mock = new ZefixTestData.Mock(ZefixTestData.SEARCH_JSON);
    Test.setMock(HttpCalloutMock.class, mock);

    String result = ZefixSearchController.search(null, 'Qube', true, null);
    Assert.areEqual(ZefixTestData.SEARCH_JSON, result);
    Assert.areEqual(
      'callout:ZefixRestApi/api/v1/company/search',
      mock.lastRequest.getEndpoint()
    );

    mock.body = ZefixTestData.DETAIL_JSON;
    String detail = ZefixSearchController.detail('Zefix', '276064');
    Assert.areEqual(ZefixTestData.DETAIL_JSON, detail);
    Assert.areEqual(
      'callout:Zefix/api/v1/company/ehraid/276064',
      mock.lastRequest.getEndpoint()
    );

    String byUid = ZefixSearchController.detailByUid(null, 'CHE-101.889.707');
    Assert.areEqual(ZefixTestData.DETAIL_JSON, byUid);
    Assert.areEqual(
      'callout:ZefixRestApi/api/v1/company/uid/CHE101889707',
      mock.lastRequest.getEndpoint()
    );
  }

  @IsTest
  static void errorsAreWrappedForTheClient() {
    try {
      ZefixSearchController.search(null, 'Qu', true, null);
      Assert.fail('expected AuraHandledException');
    } catch (AuraHandledException e) {
      Assert.isNotNull(e.getMessage());
    }
    try {
      ZefixSearchController.detail(null, '');
      Assert.fail('expected AuraHandledException');
    } catch (AuraHandledException e) {
      Assert.isNotNull(e.getMessage());
    }
    try {
      ZefixSearchController.detailByUid(null, ' ');
      Assert.fail('expected AuraHandledException');
    } catch (AuraHandledException e) {
      Assert.isNotNull(e.getMessage());
    }
  }
}
