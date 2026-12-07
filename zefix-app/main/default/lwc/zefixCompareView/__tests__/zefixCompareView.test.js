import { createElement } from "lwc";
import ZefixCompareView from "c/zefixCompareView";
import { FlowAttributeChangeEventName } from "lightning/flowSupport";
import preview from "@salesforce/apex/ZefixCompareController.preview";

jest.mock(
  "@salesforce/apex/ZefixCompareController.preview",
  () => ({ default: jest.fn() }),
  { virtual: true }
);

const ACCOUNT_ID = "001000000000001AAA";

function previewResult(overrides = {}) {
  return {
    current: {
      Id: ACCOUNT_ID,
      Name: "Bekon Koralle",
      BillingStreet: null,
      BillingPostalCode: null,
      BillingCity: null,
      ...overrides.current
    },
    proposal: {
      proposedName: "Bekon-Koralle AG",
      proposedStreet: "Baselstrasse 61",
      proposedPostalCode: "6252",
      proposedCity: "Dagmersellen",
      proposedUid: "CHE-101.889.707",
      status: "ACTIVE",
      ...overrides.proposal
    },
    zefixFields: [
      {
        apiName: "Zefix_Name__c",
        label: "Firmenname",
        value: "Bekon-Koralle AG"
      },
      {
        apiName: "Zefix_ExcerptUrl__c",
        label: "HR-Auszug",
        value: "https://lu.chregister.ch/x"
      },
      {
        apiName: "Zefix_Purpose__c",
        label: "Zweck",
        value: "Herstellung\nHandel"
      }
    ]
  };
}

function flushPromises() {
  return Promise.resolve()
    .then(() => Promise.resolve())
    .then(() => Promise.resolve());
}

function mount(props = {}) {
  const el = createElement("c-zefix-compare-view", { is: ZefixCompareView });
  Object.assign(
    el,
    { recordId: ACCOUNT_ID, detailJson: '[{"name":"x"}]' },
    props
  );
  document.body.appendChild(el);
  return el;
}

function rowsByLabel(el) {
  const out = {};
  el.shadowRoot.querySelectorAll("tbody tr").forEach((tr) => {
    const cells = tr.querySelectorAll("th, td");
    out[cells[0].textContent] = {
      current: cells[1].textContent,
      proposed: cells[2].textContent,
      checkbox: cells[3].querySelector("lightning-input"),
      text: cells[3].textContent
    };
  });
  return out;
}

describe("c-zefix-compare-view", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("loads the preview imperatively and pre-ticks only empty targets", async () => {
    preview.mockResolvedValue(previewResult());
    const seen = {};
    const el = mount();
    el.addEventListener(FlowAttributeChangeEventName, (e) => {
      seen[e.detail.attributeName] = e.detail.value;
    });
    await flushPromises();

    expect(preview).toHaveBeenCalledWith({
      recordId: ACCOUNT_ID,
      detailJson: '[{"name":"x"}]'
    });
    const rows = rowsByLabel(el);
    expect(rows["c.Zefix_BusinessName"].checkbox.checked).toBe(false); // conflict stays unticked
    expect(rows["c.Zefix_Compare_BillingAddress"].checkbox.checked).toBe(true); // empty target
    expect(rows["c.Zefix_Compare_BillingAddress"].proposed).toBe(
      "Baselstrasse 61, 6252 Dagmersellen"
    );
    expect(seen).toEqual({ applyAddress: true });
    expect(el.applyAddress).toBe(true);
    expect(el.applyName).toBe(false);
  });

  it("publishes checkbox changes", async () => {
    preview.mockResolvedValue(previewResult());
    const el = mount();
    await flushPromises();
    const seen = {};
    el.addEventListener(FlowAttributeChangeEventName, (e) => {
      seen[e.detail.attributeName] = e.detail.value;
    });

    const box = rowsByLabel(el)["c.Zefix_BusinessName"].checkbox;
    box.checked = true;
    box.dispatchEvent(new CustomEvent("change"));

    expect(seen).toEqual({ applyName: true });
    expect(el.applyName).toBe(true);
  });

  it("warns about non-active companies and lists the zefix fields on demand", async () => {
    preview.mockResolvedValue(
      previewResult({ proposal: { status: "CANCELLED" } })
    );
    const el = mount();
    await flushPromises();

    expect(
      el.shadowRoot.querySelector(".slds-alert_warning").textContent
    ).toContain("c.Zefix_Compare_StatusWarning");
    expect(el.shadowRoot.querySelector("dl")).toBeNull();

    el.shadowRoot.querySelector("button").click();
    await flushPromises();

    const dl = el.shadowRoot.querySelector("dl");
    expect(dl.textContent).toContain("Firmenname");
    expect(dl.querySelector("a").getAttribute("href")).toBe(
      "https://lu.chregister.ch/x"
    );
    expect(dl.querySelector(".long-text").textContent).toBe(
      "Herstellung\nHandel"
    );
  });

  it("shows Apex errors", async () => {
    preview.mockRejectedValue({ body: { message: "Zefix-Antwort ist leer." } });
    const el = mount();
    await flushPromises();
    expect(
      el.shadowRoot.querySelector(".slds-alert_error").textContent
    ).toContain("Zefix-Antwort ist leer.");
    expect(el.shadowRoot.querySelector("table")).toBeNull();
  });

  it("does not call Apex without input", async () => {
    const el = mount({ detailJson: "" });
    await flushPromises();
    expect(preview).not.toHaveBeenCalled();
    expect(
      el.shadowRoot.querySelector(".slds-alert_error").textContent
    ).toContain("c.Zefix_Compare_NoData");
  });
});
