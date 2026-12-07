import { createElement } from "lwc";
import ZefixCompanySearch, { asUid } from "c/zefixCompanySearch";
import { FlowAttributeChangeEventName } from "lightning/flowSupport";
import search from "@salesforce/apex/ZefixSearchController.search";
import detail from "@salesforce/apex/ZefixSearchController.detail";
import detailByUid from "@salesforce/apex/ZefixSearchController.detailByUid";

jest.mock(
  "@salesforce/apex/ZefixSearchController.search",
  () => ({ default: jest.fn() }),
  {
    virtual: true
  }
);
jest.mock(
  "@salesforce/apex/ZefixSearchController.detailByUid",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/ZefixSearchController.detail",
  () => ({ default: jest.fn() }),
  {
    virtual: true
  }
);

const SEARCH_JSON = JSON.stringify([
  {
    name: "Qube AG",
    ehraid: 348639,
    uid: "CHE107721785",
    legalSeat: "Aarau",
    status: "ACTIVE"
  }
]);
const DETAIL_JSON = '[{"name":"Qube AG","ehraid":348639}]';

function flushPromises() {
  return Promise.resolve()
    .then(() => Promise.resolve())
    .then(() => Promise.resolve());
}

function mount(props = {}) {
  const el = createElement("c-zefix-company-search", {
    is: ZefixCompanySearch
  });
  Object.assign(el, props);
  document.body.appendChild(el);
  return el;
}

function watch(el) {
  const seen = {};
  el.addEventListener(FlowAttributeChangeEventName, (e) => {
    seen[e.detail.attributeName] = e.detail.value;
  });
  return seen;
}

function typeAndSearch(el, term) {
  const input = el.shadowRoot.querySelector("lightning-input[data-id='term']");
  input.value = term;
  input.dispatchEvent(new CustomEvent("change"));
  return Promise.resolve().then(() => {
    el.shadowRoot.querySelector("lightning-button").click();
  });
}

describe("c-zefix-company-search", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("searches on click, shows the picker and auto-loads the single hit", async () => {
    search.mockResolvedValue(SEARCH_JSON);
    detail.mockResolvedValue(DETAIL_JSON);
    const el = mount({ required: true });
    const seen = watch(el);

    expect(el.validate().isValid).toBe(false);
    await typeAndSearch(el, "Qube");
    await flushPromises();

    expect(search).toHaveBeenCalledWith({
      namedCredential: undefined,
      companyName: "Qube",
      activeOnly: true,
      canton: null
    });
    expect(seen.searchTerm).toBe("Qube");
    const picker = el.shadowRoot.querySelector("c-zefix-company-picker");
    expect(picker).not.toBeNull();
    expect(picker.searchResultJson).toBe(SEARCH_JSON);

    // The picker pre-selects the single hit and tells the parent.
    picker.dispatchEvent(
      new CustomEvent("select", {
        detail: { ehraid: "348639", uid: "CHE-107.721.785", name: "Qube AG" }
      })
    );
    await flushPromises();

    expect(detail).toHaveBeenCalledWith({
      namedCredential: undefined,
      ehraid: "348639"
    });
    expect(seen.selectedEhraid).toBe("348639");
    expect(seen.selectedUid).toBe("CHE-107.721.785");
    expect(seen.selectedName).toBe("Qube AG");
    expect(seen.detailJson).toBe(DETAIL_JSON);
    expect(el.validate()).toEqual({ isValid: true });
  });

  it("refuses short terms without calling Apex", async () => {
    const el = mount();
    await typeAndSearch(el, "Qu");
    await flushPromises();
    expect(search).not.toHaveBeenCalled();
    expect(el.shadowRoot.querySelector("lightning-button").disabled).toBe(true);
  });

  it("runs the search on load when prefilled and asked to", async () => {
    search.mockResolvedValue("[]");
    mount({ companyName: "Bekon", autoSearch: true, activeOnly: false });
    await flushPromises();
    expect(search).toHaveBeenCalledWith(
      expect.objectContaining({ companyName: "Bekon", activeOnly: false })
    );
  });

  it("shows Apex errors and clears a previous selection", async () => {
    search.mockRejectedValue({
      body: { message: "Zefix antwortete mit HTTP 401" }
    });
    const el = mount();
    const seen = watch(el);
    await typeAndSearch(el, "Qube");
    await flushPromises();
    expect(
      el.shadowRoot.querySelector(".slds-alert_error").textContent
    ).toContain("HTTP 401");
    expect(seen.detailJson).toBeFalsy();
    expect(el.shadowRoot.querySelector("c-zefix-company-picker")).toBeNull();
  });

  it("recognises UIDs in any spelling", () => {
    expect(asUid("CHE-101.889.707")).toBe("CHE101889707");
    expect(asUid("che 101 889 707")).toBe("CHE101889707");
    expect(asUid("CH-254.9.000.039-9")).toBeNull();
    expect(asUid("Qube AG")).toBeNull();
    expect(asUid(null)).toBeNull();
  });

  it("prefers a valid UID over the name and needs no second callout", async () => {
    const detailJson = JSON.stringify([
      {
        name: "Bekon-Koralle AG",
        ehraid: 276064,
        uid: "CHE101889707",
        legalSeat: "Dagmersellen",
        status: "ACTIVE",
        purpose: "x"
      }
    ]);
    detailByUid.mockResolvedValue(detailJson);
    const el = mount({
      companyName: "Bekon",
      uid: "CHE-101.889.707",
      autoSearch: true,
      required: true
    });
    const seen = watch(el);
    await flushPromises();

    expect(detailByUid).toHaveBeenCalledWith({
      namedCredential: undefined,
      uid: "CHE101889707"
    });
    expect(search).not.toHaveBeenCalled();
    const picker = el.shadowRoot.querySelector("c-zefix-company-picker");
    expect(JSON.parse(picker.searchResultJson)).toHaveLength(1);

    picker.dispatchEvent(
      new CustomEvent("select", {
        detail: {
          ehraid: "276064",
          uid: "CHE-101.889.707",
          name: "Bekon-Koralle AG"
        }
      })
    );
    await flushPromises();

    expect(detail).not.toHaveBeenCalled();
    expect(seen.detailJson).toBe(detailJson);
    expect(el.validate()).toEqual({ isValid: true });
  });

  it("falls back to the name when Zefix does not know the UID", async () => {
    detailByUid.mockRejectedValue({ body: { message: "HTTP 404" } });
    search.mockResolvedValue("[]");
    const el = mount({ companyName: "Bekon", uid: "CHE-999.999.999" });
    await flushPromises();

    expect(search).toHaveBeenCalledWith(
      expect.objectContaining({ companyName: "Bekon" })
    );
    expect(el.shadowRoot.textContent).toContain("c.Zefix_Search_UidFallback");
  });

  it("treats a UID typed into the search box as a direct lookup", async () => {
    detailByUid.mockResolvedValue(
      '[{"name":"X AG","ehraid":1,"uid":"CHE100000001"}]'
    );
    const el = mount();
    await typeAndSearch(el, "CHE-100.000.001");
    await flushPromises();
    expect(detailByUid).toHaveBeenCalledWith({
      namedCredential: undefined,
      uid: "CHE100000001"
    });
    expect(search).not.toHaveBeenCalled();
  });
});
