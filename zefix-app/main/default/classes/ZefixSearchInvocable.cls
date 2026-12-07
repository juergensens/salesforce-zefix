/**
 * Flow action "Zefix: Search Companies" - searches Zefix by company name and
 * returns the raw JSON list for the zefixCompanyPicker screen component.
 */
public with sharing class ZefixSearchInvocable {
  public class Request {
    @InvocableVariable(
      label='Business Name'
      required=true
      description='Beginning of the business name, at least 3 characters, * as wildcard.'
    )
    public String companyName;
    @InvocableVariable(label='Active Only' description='Default: true.')
    public Boolean activeOnly;
    @InvocableVariable(
      label='Canton'
      description='Optional, e.g. LU. Limits the search to one canton.'
    )
    public String canton;
    @InvocableVariable(
      label='Named Credential'
      description='API name of the Named Credential. Default: ZefixRestApi.'
    )
    public String namedCredential;
  }

  public class Response {
    @InvocableVariable(label='Results (JSON)')
    public String resultJson;
    @InvocableVariable(label='Result Count')
    public Integer resultCount;
    @InvocableVariable(label='Error Message')
    public String errorMessage;
  }

  @InvocableMethod(
    label='Zefix: Search Companies'
    description='Searches the commercial register by business name and returns the hits as JSON.'
    category='Zefix'
  )
  public static List<Response> run(List<Request> requests) {
    List<Response> out = new List<Response>();
    for (Request req : requests) {
      Response res = new Response();
      try {
        res.resultJson = ZefixClient.search(
          req.namedCredential,
          req.companyName,
          req.activeOnly,
          req.canton
        );
        Object parsed = JSON.deserializeUntyped(res.resultJson);
        res.resultCount = parsed instanceof List<Object>
          ? ((List<Object>) parsed).size()
          : 0;
      } catch (Exception e) {
        res.resultCount = 0;
        res.errorMessage = e.getMessage();
      }
      out.add(res);
    }
    return out;
  }
}
