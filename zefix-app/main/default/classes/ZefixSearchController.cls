/**
 * Backs the zefixCompanySearch flow screen component: name search and detail
 * fetch, called imperatively from the browser. Returns the raw Zefix JSON.
 */
public with sharing class ZefixSearchController {
  @AuraEnabled
  public static String search(
    String namedCredential,
    String companyName,
    Boolean activeOnly,
    String canton
  ) {
    try {
      return ZefixClient.search(
        namedCredential,
        companyName,
        activeOnly,
        canton
      );
    } catch (Exception e) {
      throw new AuraHandledException(e.getMessage());
    }
  }

  @AuraEnabled
  public static String detail(String namedCredential, String ehraid) {
    try {
      return ZefixClient.detailByEhraid(namedCredential, ehraid);
    } catch (Exception e) {
      throw new AuraHandledException(e.getMessage());
    }
  }

  @AuraEnabled
  public static String detailByUid(String namedCredential, String uid) {
    try {
      return ZefixClient.detailByUid(namedCredential, uid);
    } catch (Exception e) {
      throw new AuraHandledException(e.getMessage());
    }
  }
}
