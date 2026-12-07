/**
 * Flow action "Zefix: Get Company" - loads the company detail by EHRAID
 * (preferred) or UID and returns the raw JSON for zefixCompareView and
 * ZefixAccountUpdateInvocable.
 */
public with sharing class ZefixDetailInvocable {
  public class Request {
    @InvocableVariable(
      label='EHRAID'
      description='From the company picker. Takes precedence over the UID.'
    )
    public String ehraid;
    @InvocableVariable(
      label='UID'
      description='Alternative to the EHRAID, e.g. CHE-101.889.707.'
    )
    public String uid;
    @InvocableVariable(
      label='Named Credential'
      description='API name of the Named Credential. Default: ZefixRestApi.'
    )
    public String namedCredential;
  }

  public class Response {
    @InvocableVariable(label='Detail (JSON)')
    public String detailJson;
    @InvocableVariable(label='Error Message')
    public String errorMessage;
  }

  @InvocableMethod(
    label='Zefix: Get Company'
    description='Returns the full commercial register entry of a company as JSON.'
    category='Zefix'
  )
  public static List<Response> run(List<Request> requests) {
    List<Response> out = new List<Response>();
    for (Request req : requests) {
      Response res = new Response();
      try {
        res.detailJson = String.isNotBlank(req.ehraid)
          ? ZefixClient.detailByEhraid(req.namedCredential, req.ehraid)
          : ZefixClient.detailByUid(req.namedCredential, req.uid);
      } catch (Exception e) {
        res.errorMessage = e.getMessage();
      }
      out.add(res);
    }
    return out;
  }
}
