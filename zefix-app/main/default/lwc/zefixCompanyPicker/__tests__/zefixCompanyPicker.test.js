import { createElement } from "lwc";
import ZefixCompanyPicker, {
  formatUid,
  extractCompanies,
  toRow
} from "c/zefixCompanyPicker";
import { FlowAttributeChangeEventName } from "lightning/flowSupport";

const SEARCH = [
  {
    name: "Qube AG",
    ehraid: 1522108,
    uid: "CHE437191698",
    legalSeat: "Rubigen",
    legalForm: { shortName: { de: "ZN" }, name: { de: "Zweigniederlassung" } },
    status: "ACTIVE"
  },
  {
    name: "Qube AG",
    ehraid: 348639,
    uid: "CHE107721785",
    legalSeat: "Aarau",
    legalForm: { shortName: { de: "AG" }, name: { de: "Aktiengesellschaft" } },
    status: "ACTIVE"
  },
  {
    name: "Alt AG",
    ehraid: 1,
    uid: "CHE100000001",
    legalSeat: "Zug",
    legalForm: { shortName: { de: "AG" } },
    status: "CANCELLED"
  }
];

function mount(props = {}) {
  const el = createElement("c-zefix-company-picker", {
    is: ZefixCompanyPicker
  });
  Object.assign(el, props);
  document.body.appendChild(el);
  return el;
}

function changes(el) {
  const seen = {};
  el.addEventListener(FlowAttributeChangeEventName, (e) => {
    seen[e.detail.attributeName] = e.detail.value;
  });
  return seen;
}

describe("c-zefix-company-picker", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
  });

  it("formats UIDs like the Apex mapper", () => {
    expect(formatUid("CHE107721785")).toBe("CHE-107.721.785");
    expect(formatUid("che-107.721.785")).toBe("CHE-107.721.785");
    expect(formatUid("CH-254.9.000.039-9")).toBe("CH-254.9.000.039-9");
    expect(formatUid(null)).toBe("");
  });

  it("finds the company list in raw and wrapped responses", () => {
    expect(extractCompanies(SEARCH)).toBe(SEARCH);
    expect(extractCompanies({ list_set: true, list: SEARCH })).toBe(SEARCH);
    expect(extractCompanies({ a: [], b: [] })).toBeNull();
    expect(extractCompanies("x")).toBeNull();
  });

  it("builds rows with translated status labels and the Zefix link", () => {
    const row = toRow(SEARCH[2], 0, "de");
    expect(row).toMatchObject({
      key: "1",
      ehraid: "1",
      uid: "CHE-100.000.001",
      legalForm: "AG",
      statusLabel: "c.Zefix_Status_Cancelled",
      link: "https://www.zefix.ch/de/search/entity/list/firm/1"
    });
  });

  it("shows the full legal form, short form only as fallback", () => {
    expect(toRow(SEARCH[0], 0, "de").legalForm).toBe("Zweigniederlassung");
    expect(toRow(SEARCH[2], 0, "de").legalForm).toBe("AG");
  });

  it("uses the user's language for legal form and link, German as fallback", () => {
    const company = {
      ehraid: 7,
      legalForm: {
        name: { de: "Einzelunternehmen", fr: "Entreprise individuelle" }
      }
    };
    expect(toRow(company, 0, "fr")).toMatchObject({
      legalForm: "Entreprise individuelle",
      link: "https://www.zefix.ch/fr/search/entity/list/firm/7"
    });
    expect(toRow(company, 0, "it")).toMatchObject({
      legalForm: "Einzelunternehmen",
      link: "https://www.zefix.ch/it/search/entity/list/firm/7"
    });
  });

  it("renders the rows, active companies first, sorted by name and seat", () => {
    const el = mount({ searchResultJson: JSON.stringify(SEARCH) });
    const table = el.shadowRoot.querySelector("lightning-datatable");
    expect(table).not.toBeNull();
    expect(table.data.map((r) => `${r.name}/${r.legalSeat}`)).toEqual([
      "Qube AG/Aarau",
      "Qube AG/Rubigen",
      "Alt AG/Zug"
    ]);
    expect(table.selectedRows).toEqual([]);
  });

  it("shows the status column only when not every company is active", () => {
    const fields = (el) =>
      el.shadowRoot
        .querySelector("lightning-datatable")
        .columns.map((c) => c.fieldName);

    const mixed = mount({ searchResultJson: JSON.stringify(SEARCH) });
    expect(fields(mixed)).toEqual([
      "name",
      "legalForm",
      "legalSeat",
      "statusLabel",
      "link"
    ]);

    const active = mount({
      searchResultJson: JSON.stringify(SEARCH.slice(0, 2))
    });
    expect(fields(active)).toEqual(["name", "legalForm", "legalSeat", "link"]);
  });

  it("publishes the selection to the flow", () => {
    const el = mount({ searchResultJson: JSON.stringify(SEARCH) });
    const seen = changes(el);
    const table = el.shadowRoot.querySelector("lightning-datatable");

    table.dispatchEvent(
      new CustomEvent("rowselection", {
        detail: { selectedRows: [table.data[0]] }
      })
    );

    expect(seen).toEqual({
      selectedEhraid: "348639",
      selectedUid: "CHE-107.721.785",
      selectedName: "Qube AG"
    });
    expect(el.selectedEhraid).toBe("348639");
    expect(el.validate()).toEqual({ isValid: true });
  });

  it("pre-selects a single hit when asked to", () => {
    const el = mount({ autoSelectSingle: true });
    const seen = changes(el);
    el.searchResultJson = JSON.stringify([SEARCH[1]]);
    expect(seen.selectedEhraid).toBe("348639");
    return Promise.resolve().then(() => {
      expect(
        el.shadowRoot.querySelector("lightning-datatable").selectedRows
      ).toEqual(["348639"]);
    });
  });

  it("blocks Next while required and nothing is selected", () => {
    const el = mount({
      required: true,
      searchResultJson: JSON.stringify(SEARCH)
    });
    expect(el.validate()).toEqual({
      isValid: false,
      errorMessage: "c.Zefix_Picker_MissingSelection"
    });
  });

  it("shows an empty state and a parse error", () => {
    const el = mount({ searchResultJson: "[]" });
    expect(el.shadowRoot.textContent).toContain("c.Zefix_Picker_Empty");
    el.searchResultJson = "{not json";
    return Promise.resolve().then(() => {
      expect(
        el.shadowRoot.querySelector(".slds-alert_error").textContent
      ).toContain("c.Zefix_Error_Unreadable");
    });
  });
});
