/** Shared fixtures and HTTP mock for the Zefix tests. */
@IsTest
public class ZefixTestData {
  public static final String DETAIL_JSON =
    '[{"zefixDetailWeb_set":true,"uid_set":true,"uid":"CHE101889707","status":"ACTIVE",' +
    '"sogcPub":[' +
    '{"sogcId":1006693595,"sogcDate":"2026-07-01","registryOfCommerceCanton":"LU","message":"<FT TYPE=F>Bekon-Koralle AG</FT>, in <FT TYPE=S>Dagmersellen</FT>. Eingetragene Personen neu: Schiller, Uwe."},' +
    '{"sogcId":1006160781,"sogcDate":"2024-10-23","message":"Zweitälteste Meldung."},' +
    '{"sogcId":1005247500,"sogcDate":"2021-07-13","message":"Dritte Meldung."},' +
    '{"sogcId":1004941594,"sogcDate":"2020-07-21","message":"Vierte Meldung, darf nicht erscheinen."}' +
    '],' +
    '"sogcDate":"2026-07-01","registryOfCommerceId":100,' +
    '"purpose":"Herstellung von und Handel mit technischen Artikeln.",' +
    '"oldNames":[{"sequenceNr":950,"name":"Bekon-Hettich AG"}],' +
    '"name":"Bekon-Koralle AG","legalSeatId":1125,"legalSeat":"Dagmersellen",' +
    '"legalForm":{"uid":"0106","shortName":{"de":"AG"},"name":{"de":"Aktiengesellschaft","fr":"Société anonyme"},"id":3},' +
    '"ehraid":276064,"deletionDate_set":true,"chid":"CH10030045978",' +
    '"capitalNominal":"1000000","capitalCurrency":"CHF",' +
    '"cantonalExcerptWeb":"https://lu.chregister.ch/cr-portal/auszug/auszug.xhtml?uid=CHE-101.889.707",' +
    '"canton":"LU",' +
    '"auditCompanies":[{"uid":"CHE255496640","name":"KPMG AG","legalSeat":"St. Gallen"}],' +
    '"address":{"swissZipCode":"6252","street":"Baselstrasse","poBox":"","organisation":"Bekon-Koralle AG","houseNumber":"61","city":"Dagmersellen","careOf":"","addon":""}' +
    '}]';

  public static final String SEARCH_JSON =
    '[{"name":"Qube AG","ehraid":348639,"uid":"CHE107721785","legalSeat":"Aarau",' +
    '"legalForm":{"id":3,"uid":"0106","name":{"de":"Aktiengesellschaft"},"shortName":{"de":"AG"}},"status":"ACTIVE","sogcDate":"2026-07-14","deletionDate":null},' +
    '{"name":"Qube AG","ehraid":1522108,"uid":"CHE437191698","legalSeat":"Rubigen",' +
    '"legalForm":{"id":9,"uid":"0151","name":{"de":"Zweigniederlassung"},"shortName":{"de":"ZN"}},"status":"ACTIVE","sogcDate":"2022-02-03","deletionDate":null}]';

  public static Account insertAccount() {
    Account a = new Account(Name = 'Bekon Koralle', BillingCity = 'Altdorf');
    insert a;
    return a;
  }

  /**
   * User with the permission set "Zefix User". Tests run as this user so
   * they also pass in a fresh org where no profile has access to the Zefix
   * fields yet.
   */
  public static User zefixUser() {
    User u = new User(
      ProfileId = UserInfo.getProfileId(),
      Username = 'zefix.test.' +
        String.valueOf(Math.abs(Crypto.getRandomLong())) +
        '@example.com',
      LastName = 'Zefix Test',
      Alias = 'zefixt',
      Email = 'zefix.test@example.com',
      TimeZoneSidKey = 'Europe/Zurich',
      LocaleSidKey = 'de_CH',
      EmailEncodingKey = 'UTF-8',
      LanguageLocaleKey = 'de'
    );
    // Setup objects in their own context to avoid mixed DML with the test data.
    System.runAs(new User(Id = UserInfo.getUserId())) {
      insert u;
      insert new PermissionSetAssignment(
        AssigneeId = u.Id,
        PermissionSetId = [
          SELECT Id
          FROM PermissionSet
          WHERE Name = 'Zefix_User'
          LIMIT 1
        ]
        .Id
      );
    }
    return u;
  }

  /** Billing country code of an in-memory Account, with or without country picklists. */
  public static String countryOf(Account a) {
    return (String) a.get(ZefixMapper.countryField());
  }

  /** Billing country code as stored, with or without country picklists. */
  public static String savedCountry(Id accountId) {
    Account a = Database.query(
      'SELECT ' +
        ZefixMapper.countryField() +
        ' FROM Account WHERE Id = :accountId'
    );
    return countryOf(a);
  }

  public class Mock implements HttpCalloutMock {
    public Integer statusCode = 200;
    public String body;
    public HttpRequest lastRequest;

    public Mock(String body) {
      this.body = body;
    }

    public HttpResponse respond(HttpRequest req) {
      lastRequest = req;
      HttpResponse res = new HttpResponse();
      res.setStatusCode(statusCode);
      res.setStatus(statusCode == 200 ? 'OK' : 'Error');
      res.setHeader('Content-Type', 'application/json');
      res.setBody(body);
      return res;
    }
  }
}
