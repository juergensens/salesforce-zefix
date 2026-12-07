/**
 * Flow action "Zefix: Update Account".
 * Writes all Zefix_* fields from the detail response and, when ticked in the
 * compare screen, overrides Name and billing address.
 * Without an Account Id a new Account is created from the Zefix data
 * (name and address are then always taken over).
 */
public with sharing class ZefixAccountUpdateInvocable {
  public class Request {
    @InvocableVariable(
      label='Account Id'
      description='Leave empty to create a new Account from the Zefix data.'
    )
    public Id accountId;
    @InvocableVariable(
      label='Zefix Detail (JSON)'
      required=true
      description='Body of the Zefix detail response, e.g. output of "Zefix: Get Company" or of the component "Zefix Company Search".'
    )
    public String detailJson;
    @InvocableVariable(
      label='Apply Business Name'
      description='Sets Account.Name to the name in the commercial register.'
    )
    public Boolean applyName;
    @InvocableVariable(
      label='Apply Address'
      description='Sets the billing address (street, postal code, city, country = CH) to the registered address.'
    )
    public Boolean applyAddress;
  }

  public class Response {
    @InvocableVariable(
      label='Account Id'
      description='Id of the updated or newly created Account.'
    )
    public Id accountId;
    @InvocableVariable(label='Success')
    public Boolean success;
    @InvocableVariable(label='Message')
    public String message;
  }

  @InvocableMethod(
    label='Zefix: Update Account'
    description='Writes the Zefix fields to the Account and optionally applies name and address. Without an Account Id a new Account is created.'
    category='Zefix'
  )
  public static List<Response> run(List<Request> requests) {
    List<Response> responses = new List<Response>();
    List<Account> toInsert = new List<Account>();
    List<Response> insertResponses = new List<Response>();
    List<Account> toUpdate = new List<Account>();
    List<Response> updateResponses = new List<Response>();

    for (Request req : requests) {
      Response res = new Response();
      res.accountId = req.accountId;
      responses.add(res);
      try {
        ZefixMapper.Result mapped = ZefixMapper.fromJson(req.detailJson);
        Boolean creating = req.accountId == null;
        Account acc = creating
          ? new Account()
          : new Account(Id = req.accountId);
        ZefixMapper.applyTo(
          acc,
          mapped,
          creating || req.applyName == true,
          creating || req.applyAddress == true
        );
        if (creating) {
          toInsert.add(acc);
          insertResponses.add(res);
        } else {
          toUpdate.add(acc);
          updateResponses.add(res);
        }
      } catch (Exception e) {
        res.success = false;
        res.message = e.getMessage();
      }
    }

    save(toInsert, insertResponses, AccessType.CREATABLE);
    save(toUpdate, updateResponses, AccessType.UPDATABLE);
    return responses;
  }

  private static void save(
    List<Account> records,
    List<Response> responses,
    AccessType access
  ) {
    if (records.isEmpty()) {
      return;
    }
    SObjectAccessDecision decision = Security.stripInaccessible(
      access,
      records
    );
    List<Account> allowed = (List<Account>) decision.getRecords();
    List<Database.SaveResult> results = access == AccessType.CREATABLE
      ? Database.insert(allowed, false)
      : Database.update(allowed, false);
    Set<String> removed = decision.getRemovedFields().containsKey('Account')
      ? decision.getRemovedFields().get('Account')
      : new Set<String>();

    for (Integer i = 0; i < results.size(); i++) {
      Response res = responses[i];
      res.success = results[i].isSuccess();
      if (res.success) {
        res.accountId = results[i].getId();
        if (!removed.isEmpty()) {
          res.message = String.format(
            System.Label.Zefix_Error_SkippedFields,
            new List<Object>{ String.join(new List<String>(removed), ', ') }
          );
        }
      } else {
        List<String> errors = new List<String>();
        for (Database.Error err : results[i].getErrors()) {
          errors.add(err.getMessage());
        }
        res.message = String.join(errors, '; ');
      }
    }
  }
}
