/**
 * Turns a Zefix company detail response (JSON) into Account field values.
 *
 * The Zefix_* fields are always written (including the normalised UID in
 * Zefix_UID__c); the proposal for Name and billing address is applied only when
 * the user ticks it in the compare screen.
 * The parser is tolerant: it accepts the raw REST body (an array with one
 * company or a single object) as well as the serialised External-Services
 * shape with its "*_set" marker fields.
 */
public with sharing class ZefixMapper {
  public static final Integer MAX_SHAB_MESSAGES = 3;
  public static final String COUNTRY_CODE = 'CH';

  private static final Map<String, Integer> TEXT_LENGTHS = new Map<String, Integer>{
    'Zefix_Name__c' => 255,
    'Zefix_LegalFormCode__c' => 4,
    'Zefix_LegalSeat__c' => 80,
    'Zefix_Street__c' => 255,
    'Zefix_PostalCode__c' => 10,
    'Zefix_City__c' => 80,
    'Zefix_Purpose__c' => 10000,
    'Zefix_CapitalCurrency__c' => 3,
    'Zefix_FormerNames__c' => 255,
    'Zefix_Auditors__c' => 255,
    'Zefix_SogcPublications__c' => 32000,
    'Zefix_UID__c' => 20
  };

  /**
   * Zefix legal form id -> picklist value of Zefix_LegalForm__c. Ids and names
   * as published on zefix.ch (ZefixREST/api/v1/legalForm).
   */
  private static final Map<Integer, String> LEGAL_FORM_BY_ID = new Map<Integer, String>{
    1 => 'SOLE_PROPRIETORSHIP',
    2 => 'GENERAL_PARTNERSHIP',
    3 => 'CORPORATION',
    4 => 'LIMITED_LIABILITY_COMPANY',
    5 => 'COOPERATIVE',
    6 => 'ASSOCIATION',
    7 => 'FOUNDATION',
    8 => 'PUBLIC_LAW_INSTITUTION',
    9 => 'BRANCH',
    10 => 'LIMITED_PARTNERSHIP',
    11 => 'FOREIGN_BRANCH',
    12 => 'PARTNERSHIP_LIMITED_BY_SHARES',
    13 => 'SPECIAL_LEGAL_FORM',
    14 => 'UNDIVIDED_OWNERSHIP',
    15 => 'SICAF',
    16 => 'SICAV',
    17 => 'LP_COLLECTIVE_INVESTMENT',
    18 => 'NON_COMMERCIAL_PROXY'
  };

  /** Fallback when a response carries no id: German name -> picklist value. */
  private static final Map<String, String> LEGAL_FORM_BY_GERMAN_NAME = new Map<String, String>{
    'einzelunternehmen' => 'SOLE_PROPRIETORSHIP',
    'kollektivgesellschaft' => 'GENERAL_PARTNERSHIP',
    'aktiengesellschaft' => 'CORPORATION',
    'gesellschaft mit beschränkter haftung' => 'LIMITED_LIABILITY_COMPANY',
    'genossenschaft' => 'COOPERATIVE',
    'verein' => 'ASSOCIATION',
    'stiftung' => 'FOUNDATION',
    'institut des öffentlichen rechts' => 'PUBLIC_LAW_INSTITUTION',
    'zweigniederlassung' => 'BRANCH',
    'kommanditgesellschaft' => 'LIMITED_PARTNERSHIP',
    'zweigniederlassung einer ausl. gesellschaft' => 'FOREIGN_BRANCH',
    'kommanditaktiengesellschaft' => 'PARTNERSHIP_LIMITED_BY_SHARES',
    'besondere rechtsform' => 'SPECIAL_LEGAL_FORM',
    'gemeinderschaft' => 'UNDIVIDED_OWNERSHIP',
    'investmentgesellschaft mit festem kapital' => 'SICAF',
    'investmentgesellschaft mit variablem kapital' => 'SICAV',
    'kommanditgesellschaft für kollektive kapitalanlagen' => 'LP_COLLECTIVE_INVESTMENT',
    'nichtkaufmännische prokura' => 'NON_COMMERCIAL_PROXY'
  };

  public class ZefixMappingException extends Exception {
  }

  public class Result {
    /** Account with only the Zefix_* fields populated. */
    @AuraEnabled
    public Account zefixValues;
    @AuraEnabled
    public String proposedName;
    @AuraEnabled
    public String proposedStreet;
    @AuraEnabled
    public String proposedPostalCode;
    @AuraEnabled
    public String proposedCity;
    @AuraEnabled
    public String proposedUid;
    @AuraEnabled
    public String status;
  }

  public static Result fromJson(String detailJson) {
    Map<String, Object> company = firstCompany(detailJson);
    Result r = new Result();
    Account a = new Account();

    Object ehraid = company.get('ehraid');
    if (
      ehraid instanceof Integer ||
      ehraid instanceof Long ||
      ehraid instanceof Decimal
    ) {
      a.Zefix_EHRAID__c = Decimal.valueOf(String.valueOf(ehraid));
    } else if (ehraid instanceof String && String.isNotBlank((String) ehraid)) {
      a.Zefix_EHRAID__c = Decimal.valueOf((String) ehraid);
    }

    r.proposedUid = normalizeUid(str(company, 'uid'));
    a.Zefix_UID__c = cut('Zefix_UID__c', r.proposedUid);

    r.proposedName = str(company, 'name');
    a.Zefix_Name__c = cut('Zefix_Name__c', r.proposedName);

    Map<String, Object> legalForm = obj(company, 'legalForm');
    a.Zefix_LegalForm__c = legalFormKey(legalForm);
    a.Zefix_LegalFormCode__c = cut(
      'Zefix_LegalFormCode__c',
      str(legalForm, 'uid')
    );

    r.status = str(company, 'status');
    a.Zefix_Status__c = r.status;
    a.Zefix_DeletionDate__c = toDate(str(company, 'deletionDate'));

    a.Zefix_Canton__c = str(company, 'canton');
    a.Zefix_LegalSeat__c = cut('Zefix_LegalSeat__c', str(company, 'legalSeat'));

    Map<String, Object> address = obj(company, 'address');
    r.proposedStreet = buildStreet(address);
    r.proposedPostalCode = str(address, 'swissZipCode');
    r.proposedCity = str(address, 'city');
    a.Zefix_Street__c = cut('Zefix_Street__c', r.proposedStreet);
    a.Zefix_PostalCode__c = cut('Zefix_PostalCode__c', r.proposedPostalCode);
    a.Zefix_City__c = cut('Zefix_City__c', r.proposedCity);

    a.Zefix_Purpose__c = cut(
      'Zefix_Purpose__c',
      plainText(str(company, 'purpose'))
    );
    a.Zefix_Capital__c = toDecimal(str(company, 'capitalNominal'));
    a.Zefix_CapitalCurrency__c = cut(
      'Zefix_CapitalCurrency__c',
      str(company, 'capitalCurrency')
    );

    a.Zefix_FormerNames__c = cut(
      'Zefix_FormerNames__c',
      joinNames(company, 'oldNames')
    );
    a.Zefix_Auditors__c = cut(
      'Zefix_Auditors__c',
      joinNames(company, 'auditCompanies')
    );

    a.Zefix_LastSogcDate__c = toDate(str(company, 'sogcDate'));
    a.Zefix_SogcPublications__c = cut(
      'Zefix_SogcPublications__c',
      buildShabMessages(company)
    );
    a.Zefix_ExcerptUrl__c = str(company, 'cantonalExcerptWeb');
    a.Zefix_LastSync__c = System.now();

    r.zefixValues = a;
    return r;
  }

  /**
   * Copies the Zefix_* values onto the target Account and applies the
   * optional overrides for Name and billing address.
   */
  public static void applyTo(
    Account target,
    Result r,
    Boolean applyName,
    Boolean applyAddress
  ) {
    for (String field : r.zefixValues.getPopulatedFieldsAsMap().keySet()) {
      target.put(field, r.zefixValues.get(field));
    }
    if (applyName == true && String.isNotBlank(r.proposedName)) {
      target.Name = r.proposedName;
    }
    if (applyAddress == true && String.isNotBlank(r.proposedCity)) {
      target.BillingStreet = r.proposedStreet;
      target.BillingPostalCode = r.proposedPostalCode;
      target.BillingCity = r.proposedCity;
      setCountry(target);
    }
  }

  /**
   * True when the org uses State and Country/Territory Picklists. Then only
   * BillingCountryCode accepts the ISO code; BillingCountry expects the name.
   */
  public static Boolean usesCountryPicklist {
    get {
      if (usesCountryPicklist == null) {
        usesCountryPicklist = Schema.SObjectType.Account.fields.getMap()
          .containsKey('billingcountrycode');
      }
      return usesCountryPicklist;
    }
    private set;
  }

  /** Billing country field that takes the ISO code in this org. */
  public static String countryField() {
    return usesCountryPicklist ? 'BillingCountryCode' : 'BillingCountry';
  }

  /** Sets the billing country to Switzerland, with or without country picklists. */
  public static void setCountry(Account target) {
    target.put(countryField(), COUNTRY_CODE);
  }

  /** CHE101889707 -> CHE-101.889.707; anything else is returned trimmed. */
  public static String normalizeUid(String raw) {
    if (String.isBlank(raw)) {
      return null;
    }
    String compact = raw.toUpperCase().replaceAll('[^A-Z0-9]', '');
    if (compact.startsWith('CHE') && compact.length() == 12) {
      return 'CHE-' +
        compact.substring(3, 6) +
        '.' +
        compact.substring(6, 9) +
        '.' +
        compact.substring(9, 12);
    }
    return raw.trim();
  }

  /**
   * Picklist value for the legal form: by Zefix id, else by German name.
   * Unknown legal forms stay empty; Zefix_LegalFormCode__c still holds the code.
   */
  @TestVisible
  private static String legalFormKey(Map<String, Object> legalForm) {
    if (legalForm == null) {
      return null;
    }
    String id = str(legalForm, 'id');
    if (id != null && id.isNumeric()) {
      String key = LEGAL_FORM_BY_ID.get(Integer.valueOf(id));
      if (key != null) {
        return key;
      }
    }
    String germanName = str(obj(legalForm, 'name'), 'de');
    return germanName == null
      ? null
      : LEGAL_FORM_BY_GERMAN_NAME.get(germanName.toLowerCase());
  }

  // ---------------------------------------------------------------- parsing

  @TestVisible
  private static Map<String, Object> firstCompany(String detailJson) {
    if (String.isBlank(detailJson)) {
      throw new ZefixMappingException(System.Label.Zefix_Error_EmptyResponse);
    }
    Object parsed;
    try {
      parsed = JSON.deserializeUntyped(detailJson);
    } catch (Exception e) {
      throw new ZefixMappingException(
        String.format(
          System.Label.Zefix_Error_InvalidJson,
          new List<Object>{ e.getMessage() }
        )
      );
    }
    if (parsed instanceof List<Object>) {
      List<Object> items = (List<Object>) parsed;
      if (items.isEmpty()) {
        throw new ZefixMappingException(System.Label.Zefix_Error_NoCompany);
      }
      parsed = items[0];
    }
    if (!(parsed instanceof Map<String, Object>)) {
      throw new ZefixMappingException(
        System.Label.Zefix_Error_UnexpectedFormat
      );
    }
    return (Map<String, Object>) parsed;
  }

  private static String str(Map<String, Object> m, String key) {
    if (m == null) {
      return null;
    }
    Object v = m.get(key);
    if (v == null) {
      return null;
    }
    String s = String.valueOf(v).trim();
    return s == '' ? null : s;
  }

  private static Map<String, Object> obj(Map<String, Object> m, String key) {
    if (m == null) {
      return null;
    }
    Object v = m.get(key);
    return v instanceof Map<String, Object> ? (Map<String, Object>) v : null;
  }

  private static List<Object> lst(Map<String, Object> m, String key) {
    if (m == null) {
      return new List<Object>();
    }
    Object v = m.get(key);
    return v instanceof List<Object> ? (List<Object>) v : new List<Object>();
  }

  private static String cut(String field, String value) {
    Integer max = TEXT_LENGTHS.get(field);
    if (value == null || max == null || value.length() <= max) {
      return value;
    }
    return value.substring(0, max);
  }

  private static Date toDate(String iso) {
    if (String.isBlank(iso)) {
      return null;
    }
    try {
      return Date.valueOf(iso.substring(0, 10));
    } catch (Exception e) {
      return null;
    }
  }

  private static Decimal toDecimal(String s) {
    if (String.isBlank(s)) {
      return null;
    }
    try {
      return Decimal.valueOf(s.replaceAll('[^0-9.\\-]', ''));
    } catch (Exception e) {
      return null;
    }
  }

  private static String buildStreet(Map<String, Object> address) {
    if (address == null) {
      return null;
    }
    List<String> parts = new List<String>();
    String careOf = str(address, 'careOf');
    if (careOf != null) {
      parts.add(
        careOf.toLowerCase().startsWith('c/o') ? careOf : 'c/o ' + careOf
      );
    }
    String street = str(address, 'street');
    String houseNumber = str(address, 'houseNumber');
    if (street != null) {
      parts.add(houseNumber == null ? street : street + ' ' + houseNumber);
    }
    String addon = str(address, 'addon');
    if (addon != null) {
      parts.add(addon);
    }
    String poBox = str(address, 'poBox');
    if (poBox != null) {
      // A bare number gets the word "PO Box" in the user's language;
      // text such as "Postfach 12" or "Case postale 5" is kept as delivered.
      parts.add(
        poBox.isNumeric() ? System.Label.Zefix_PoBox + ' ' + poBox : poBox
      );
    }
    return parts.isEmpty() ? null : String.join(parts, ', ');
  }

  private static String joinNames(Map<String, Object> company, String key) {
    List<String> names = new List<String>();
    for (Object o : lst(company, key)) {
      if (o instanceof Map<String, Object>) {
        String n = str((Map<String, Object>) o, 'name');
        if (n != null) {
          names.add(n);
        }
      }
    }
    return names.isEmpty() ? null : String.join(names, '; ');
  }

  /**
   * Zefix delivers SOGC messages as HTML fragments: markup tags (<FT TYPE=F>)
   * and entities such as &apos; (Swiss thousands separator in CHF 1'000.00),
   * &amp; or &#39;. Returns plain text with single spaces.
   */
  @TestVisible
  private static String plainText(String html) {
    if (html == null) {
      return null;
    }
    String s = html.replaceAll('(?i)<br\\s*/?>', ' ').replaceAll('<[^>]+>', '');
    // unescapeHtml4 does not know &apos; (XML/HTML5 only)
    s = s.replace('&apos;', '\'').unescapeHtml4();
    // non-breaking spaces (&nbsp;) are not whitespace for normalizeSpace()
    return s.replace('\u00A0', ' ').normalizeSpace();
  }

  private static String buildShabMessages(Map<String, Object> company) {
    List<Publication> pubs = new List<Publication>();
    for (Object o : lst(company, 'sogcPub')) {
      if (!(o instanceof Map<String, Object>)) {
        continue;
      }
      Map<String, Object> p = (Map<String, Object>) o;
      String message = str(p, 'message');
      if (message == null) {
        continue;
      }
      pubs.add(new Publication(toDate(str(p, 'sogcDate')), plainText(message)));
    }
    pubs.sort();
    List<String> lines = new List<String>();
    for (Integer i = 0; i < pubs.size() && i < MAX_SHAB_MESSAGES; i++) {
      lines.add(pubs[i].format());
    }
    return lines.isEmpty() ? null : String.join(lines, '\n\n');
  }

  /** Newest publication first. */
  private class Publication implements Comparable {
    Date sogcDate;
    String message;

    Publication(Date sogcDate, String message) {
      this.sogcDate = sogcDate;
      this.message = message;
    }

    public Integer compareTo(Object other) {
      Publication o = (Publication) other;
      if (sogcDate == o.sogcDate) {
        return 0;
      }
      if (sogcDate == null) {
        return 1;
      }
      if (o.sogcDate == null) {
        return -1;
      }
      return sogcDate > o.sogcDate ? -1 : 1;
    }

    String format() {
      return (sogcDate == null ? '' : formatDate(sogcDate) + ': ') + message;
    }
  }

  public static String formatDate(Date d) {
    return d == null
      ? null
      : Datetime.newInstanceGmt(d.year(), d.month(), d.day())
          .formatGmt('dd.MM.yyyy');
  }
}
