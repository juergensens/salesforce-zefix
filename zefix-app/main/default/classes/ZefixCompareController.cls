/**
 * Backs the zefixCompareView flow screen component: returns the current
 * Account values next to what the Zefix detail response would write.
 * Called imperatively (Apex @wire adapters do not fire in the /flow/ runtime).
 */
public with sharing class ZefixCompareController {
  public class FieldValue {
    @AuraEnabled
    public String apiName;
    @AuraEnabled
    public String label;
    @AuraEnabled
    public String value;
  }

  public class Preview {
    @AuraEnabled
    public Account current;
    @AuraEnabled
    public ZefixMapper.Result proposal;
    @AuraEnabled
    public List<FieldValue> zefixFields = new List<FieldValue>();
  }

  @AuraEnabled
  public static Preview preview(Id recordId, String detailJson) {
    try {
      Preview p = new Preview();
      p.proposal = ZefixMapper.fromJson(detailJson);
      p.current = [
        SELECT
          Id,
          Name,
          BillingStreet,
          BillingPostalCode,
          BillingCity,
          BillingCountry,
          Zefix_LastSync__c
        FROM Account
        WHERE Id = :recordId
        WITH USER_MODE
        LIMIT 1
      ];
      p.zefixFields = describeValues(p.proposal.zefixValues);
      return p;
    } catch (Exception e) {
      throw new AuraHandledException(e.getMessage());
    }
  }

  private static List<FieldValue> describeValues(Account zefixValues) {
    Map<String, Schema.SObjectField> fields = Schema.SObjectType.Account.fields.getMap();
    List<FieldValue> out = new List<FieldValue>();
    // Fixed order so the screen reads top-down like the field groups.
    for (
      String apiName : new List<String>{
        'Zefix_Name__c',
        'Zefix_LegalForm__c',
        'Zefix_Status__c',
        'Zefix_DeletionDate__c',
        'Zefix_UID__c',
        'Zefix_EHRAID__c',
        'Zefix_Canton__c',
        'Zefix_LegalSeat__c',
        'Zefix_Street__c',
        'Zefix_PostalCode__c',
        'Zefix_City__c',
        'Zefix_Capital__c',
        'Zefix_CapitalCurrency__c',
        'Zefix_FormerNames__c',
        'Zefix_Auditors__c',
        'Zefix_LastSogcDate__c',
        'Zefix_ExcerptUrl__c',
        'Zefix_Purpose__c',
        'Zefix_SogcPublications__c'
      }
    ) {
      Object v = zefixValues.get(apiName);
      if (v == null) {
        continue;
      }
      Schema.DescribeFieldResult describe = fields.get(apiName.toLowerCase())
        .getDescribe();
      FieldValue fv = new FieldValue();
      fv.apiName = apiName;
      fv.label = describe.getLabel().removeStart('Zefix ');
      fv.value = describe.getType() == Schema.DisplayType.PICKLIST
        ? picklistLabel(describe, String.valueOf(v))
        : display(v);
      out.add(fv);
    }
    return out;
  }

  /** Translated label of a picklist value, in the user's language. */
  private static String picklistLabel(
    Schema.DescribeFieldResult describe,
    String value
  ) {
    for (Schema.PicklistEntry entry : describe.getPicklistValues()) {
      if (entry.getValue() == value) {
        return entry.getLabel();
      }
    }
    return value;
  }

  private static String display(Object v) {
    if (v instanceof Date) {
      return ZefixMapper.formatDate((Date) v);
    }
    if (v instanceof Decimal) {
      Decimal d = (Decimal) v;
      return d.scale() == 0 ||
        d == d.setScale(0)
        ? String.valueOf(d.longValue())
        : String.valueOf(d);
    }
    return String.valueOf(v);
  }
}
