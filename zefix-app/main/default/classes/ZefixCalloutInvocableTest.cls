@IsTest
private class ZefixCalloutInvocableTest {
  @IsTest
  static void searchPostsNameAndCountsResults() {
    ZefixTestData.Mock mock = new ZefixTestData.Mock(ZefixTestData.SEARCH_JSON);
    Test.setMock(HttpCalloutMock.class, mock);
    ZefixSearchInvocable.Request req = new ZefixSearchInvocable.Request();
    req.companyName = ' Qube AG ';

    List<ZefixSearchInvocable.Response> out = ZefixSearchInvocable.run(
      new List<ZefixSearchInvocable.Request>{ req }
    );

    Assert.isNull(out[0].errorMessage);
    Assert.areEqual(2, out[0].resultCount);
    Assert.areEqual(ZefixTestData.SEARCH_JSON, out[0].resultJson);
    Assert.areEqual('POST', mock.lastRequest.getMethod());
    Assert.isTrue(
      mock.lastRequest.getEndpoint()
        .startsWith('callout:ZefixRestApi/api/v1/company/search'),
      mock.lastRequest.getEndpoint()
    );
    Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(
      mock.lastRequest.getBody()
    );
    Assert.areEqual('Qube AG', body.get('name'));
    Assert.areEqual(true, body.get('activeOnly'));
    Assert.isFalse(body.containsKey('canton'));
    Assert.isFalse(
      body.containsKey('maxEntries'),
      'only documented query fields are sent'
    );
  }

  @IsTest
  static void searchReportsHttpErrors() {
    ZefixTestData.Mock mock = new ZefixTestData.Mock(
      '{"error":"unauthorized"}'
    );
    mock.statusCode = 401;
    Test.setMock(HttpCalloutMock.class, mock);
    ZefixSearchInvocable.Request req = new ZefixSearchInvocable.Request();
    req.companyName = 'Qube';
    req.namedCredential = 'ZefixTest';

    List<ZefixSearchInvocable.Response> out = ZefixSearchInvocable.run(
      new List<ZefixSearchInvocable.Request>{ req }
    );

    Assert.isNull(out[0].resultJson);
    Assert.areEqual(0, out[0].resultCount);
    Assert.isTrue(
      out[0].errorMessage.contains('HTTP 401'),
      out[0].errorMessage
    );
    Assert.isTrue(
      mock.lastRequest.getEndpoint().startsWith('callout:ZefixTest/'),
      'custom named credential used'
    );
  }

  @IsTest
  static void searchRequiresThreeCharacters() {
    ZefixSearchInvocable.Request req = new ZefixSearchInvocable.Request();
    req.companyName = 'Qu';
    List<ZefixSearchInvocable.Response> out = ZefixSearchInvocable.run(
      new List<ZefixSearchInvocable.Request>{ req }
    );
    Assert.isTrue(
      out[0].errorMessage ==
      String.format(
        System.Label.Zefix_Error_NameTooShort,
        new List<Object>{ ZefixClient.MIN_SEARCH_LENGTH }
      ),
      out[0].errorMessage
    );
  }

  @IsTest
  static void searchPassesCanton() {
    ZefixTestData.Mock mock = new ZefixTestData.Mock(ZefixTestData.SEARCH_JSON);
    Test.setMock(HttpCalloutMock.class, mock);
    ZefixSearchInvocable.Request req = new ZefixSearchInvocable.Request();
    req.companyName = 'Qube';
    req.canton = 'ag';
    req.activeOnly = false;
    ZefixSearchInvocable.run(new List<ZefixSearchInvocable.Request>{ req });
    Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(
      mock.lastRequest.getBody()
    );
    Assert.areEqual('AG', body.get('canton'));
    Assert.areEqual(false, body.get('activeOnly'));
  }

  @IsTest
  static void detailPrefersEhraidOverUid() {
    ZefixTestData.Mock mock = new ZefixTestData.Mock(ZefixTestData.DETAIL_JSON);
    Test.setMock(HttpCalloutMock.class, mock);
    ZefixDetailInvocable.Request req = new ZefixDetailInvocable.Request();
    req.ehraid = '276064';
    req.uid = 'CHE-101.889.707';

    List<ZefixDetailInvocable.Response> out = ZefixDetailInvocable.run(
      new List<ZefixDetailInvocable.Request>{ req }
    );

    Assert.isNull(out[0].errorMessage);
    Assert.areEqual(ZefixTestData.DETAIL_JSON, out[0].detailJson);
    Assert.areEqual('GET', mock.lastRequest.getMethod());
    Assert.areEqual(
      'callout:ZefixRestApi/api/v1/company/ehraid/276064',
      mock.lastRequest.getEndpoint()
    );
  }

  @IsTest
  static void detailByUidStripsFormatting() {
    ZefixTestData.Mock mock = new ZefixTestData.Mock(ZefixTestData.DETAIL_JSON);
    Test.setMock(HttpCalloutMock.class, mock);
    ZefixDetailInvocable.Request req = new ZefixDetailInvocable.Request();
    req.uid = 'CHE-101.889.707';

    ZefixDetailInvocable.run(new List<ZefixDetailInvocable.Request>{ req });

    Assert.areEqual(
      'callout:ZefixRestApi/api/v1/company/uid/CHE101889707',
      mock.lastRequest.getEndpoint()
    );
  }

  @IsTest
  static void detailWithoutKeyFails() {
    ZefixDetailInvocable.Request req = new ZefixDetailInvocable.Request();
    List<ZefixDetailInvocable.Response> out = ZefixDetailInvocable.run(
      new List<ZefixDetailInvocable.Request>{ req }
    );
    Assert.isNull(out[0].detailJson);
    Assert.isTrue(
      out[0].errorMessage == System.Label.Zefix_Error_UidMissing,
      out[0].errorMessage
    );
  }
}
