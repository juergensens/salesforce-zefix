/**
 * Thin HTTP client for the Zefix public REST API, authenticated through a
 * Named Credential (default API name "ZefixRestApi", URL https://www.zefix.admin.ch/ZefixPublicREST).
 * Returns the raw response body so Flow screens can hand it to the LWCs as a string.
 */
public with sharing class ZefixClient {
  public static final String DEFAULT_NAMED_CREDENTIAL = 'ZefixRestApi';
  public static final String DEFAULT_BASE_PATH = '/api/v1';
  public static final Integer MIN_SEARCH_LENGTH = 3;
  private static final Integer TIMEOUT_MS = 30000;

  public class ZefixCalloutException extends Exception {
  }

  /**
   * POST /company/search. Zefix matches the beginning of the company name and
   * accepts * as wildcard; it requires at least 3 characters.
   */
  public static String search(
    String namedCredential,
    String companyName,
    Boolean activeOnly,
    String canton
  ) {
    if (
      String.isBlank(companyName) ||
      companyName.trim().length() < MIN_SEARCH_LENGTH
    ) {
      throw new ZefixCalloutException(
        String.format(
          System.Label.Zefix_Error_NameTooShort,
          new List<Object>{ MIN_SEARCH_LENGTH }
        )
      );
    }
    Map<String, Object> body = new Map<String, Object>{
      'name' => companyName.trim(),
      'activeOnly' => activeOnly != false
    };
    if (String.isNotBlank(canton)) {
      body.put('canton', canton.trim().toUpperCase());
    }
    return send(
      namedCredential,
      'POST',
      '/company/search',
      JSON.serialize(body)
    );
  }

  public static String detailByEhraid(String namedCredential, String ehraid) {
    if (String.isBlank(ehraid)) {
      throw new ZefixCalloutException(System.Label.Zefix_Error_EhraidMissing);
    }
    return send(
      namedCredential,
      'GET',
      '/company/ehraid/' + ehraid.trim(),
      null
    );
  }

  public static String detailByUid(String namedCredential, String uid) {
    if (String.isBlank(uid)) {
      throw new ZefixCalloutException(System.Label.Zefix_Error_UidMissing);
    }
    String compact = uid.toUpperCase().replaceAll('[^A-Z0-9]', '');
    return send(namedCredential, 'GET', '/company/uid/' + compact, null);
  }

  private static String send(
    String namedCredential,
    String method,
    String path,
    String body
  ) {
    String nc = String.isBlank(namedCredential)
      ? DEFAULT_NAMED_CREDENTIAL
      : namedCredential.trim();
    HttpRequest req = new HttpRequest();
    req.setEndpoint('callout:' + nc + DEFAULT_BASE_PATH + path);
    req.setMethod(method);
    req.setTimeout(TIMEOUT_MS);
    req.setHeader('Accept', 'application/json');
    if (body != null) {
      req.setHeader('Content-Type', 'application/json');
      req.setBody(body);
    }
    HttpResponse res = new Http().send(req);
    if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
      String snippet = res.getBody() == null
        ? ''
        : res.getBody().abbreviate(300);
      throw new ZefixCalloutException(
        String.format(
          System.Label.Zefix_Error_Http,
          new List<Object>{ res.getStatusCode(), res.getStatus(), snippet }
        )
      );
    }
    return res.getBody();
  }
}
